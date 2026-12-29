;; bb tests/test-pq-memory.clj            files only, with a simulated gh
;; bb tests/test-pq-memory.clj --mongo    also MongoDB: needs `memory.clj up`
(require '[babashka.fs :as fs] '[babashka.process :as p] '[clojure.string :as str])
(def script "lab/pq-memory/memory.clj")
(def bb (or (System/getenv "BB") "bb"))
(def failures (atom 0))
(defn check [what ok?]
  (println (if ok? "PASS " "FAIL ") what)
  (when-not ok? (swap! failures inc)))
(defn run [env & args]
  (apply p/shell {:out :string :err :string :continue true :extra-env env} bb script args))

(def header "host,status,group,signature,detail,tested_at,mode,handshake_ms,cert_check\n")
(defn day [host-status date]
  (str header (str/join (for [[h s] host-status] (str h "," s ",,,\"a, comma\"," date "T09:17:00Z,hybrid,41,ok\n")))))

(fs/with-temp-dir [d {}]
  (let [bin (fs/create-dirs (fs/path d "bin")) hist (str (fs/path d "history"))
        zipped (fn [id files]
                 (let [src (fs/path d (str id))]
                   (doseq [[f text] files]
                     (fs/create-dirs (fs/parent (fs/path src f)))
                     (spit (str (fs/path src f)) text))
                   (fs/zip (fs/path d (str id ".zip")) [src] {:root (str src)})))
        env {"PATH" (str bin ":" (System/getenv "PATH")) "PQ_HISTORY" hist}]
    ;; 1: the first probe, six columns. 2 and 3: the same day. 4: nothing inside.
    (zipped 1 {"pq-probe.csv" "host,status,group,signature,detail,tested_at\nold.example,classical,,,,2026-12-11T18:45:00Z\n"})
    (zipped 2 {"rust/pq-probe.csv" (day {"a.example" "pq"} "2026-12-14")
               "rust/pq-probe-pure.csv" (day {"a.example" "classical"} "2026-12-14")
               "pq-probe.csv" "ignored"})
    (zipped 3 {"rust/pq-probe.csv" (day {"late.example" "pq"} "2026-12-14")})
    (zipped 4 {"pq-whitelist.md" "# no results"})
    (spit (str (fs/path bin "gh"))
          (str "#!/bin/sh\ncase \"$*\" in\n"
               " *--paginate*) printf '%s\\n' '{\"id\":3,\"created_at\":\"2026-12-14T20:00:00Z\"}' '{\"id\":2,\"created_at\":\"2026-12-14T09:00:00Z\"}' '{\"id\":1,\"created_at\":\"2026-12-11T18:45:00Z\"}' '{\"id\":4,\"created_at\":\"2026-12-12T00:00:00Z\"}';;\n"
               " *artifacts/*/zip) id=${2%/zip}; cat \"" d "/${id##*/}.zip\";;\nesac\n"))
    (fs/set-posix-file-permissions (fs/path bin "gh") "rwxr-xr-x")
    (let [r (run env "collect")
          files (sort (map fs/file-name (fs/glob hist "*.csv")))
          text #(slurp (str (fs/path hist %)))]
      (check "collect works" (zero? (:exit r)))
      (when-not (zero? (:exit r)) (println (:err r)))
      (check "one file for each day, none for an empty artifact" (= ["2026-12-11.csv" "2026-12-14.csv"] files))
      (check "six old columns become nine, in hybrid mode" (str/includes? (text "2026-12-11.csv") "2026-12-11T18:45:00Z,hybrid,,"))
      (check "the first run of a day wins" (not (str/includes? (text "2026-12-14.csv") "late.example")))
      (check "hybrid and pure are both kept" (= 3 (count (str/split-lines (text "2026-12-14.csv")))))
      (check "a comma inside a value survives" (str/includes? (text "2026-12-14.csv") "\"a, comma\""))
      (spit (str (fs/path hist "2026-12-14.csv")) "mine")
      (run env "collect")
      (check "a file we have is never overwritten" (= "mine" (text "2026-12-14.csv"))))
    (check "an unknown command fails" (= 1 (:exit (run env "dance"))))

    (when (= ["--mongo"] *command-line-args*)
      (let [hist (str (fs/create-dirs (fs/path d "story"))) env {"PQ_HISTORY" hist "PQ_DB" "pq_test"}
            put #(spit (str (fs/path hist (str %1 ".csv"))) (day %2 %1))]
        (put "2026-12-07" {"moves.example" "classical" "stays.example" "pq" "naps.example" "pq"})
        (put "2026-12-14" {"moves.example" "down" "stays.example" "pq" "naps.example" "down"})
        (put "2026-12-21" {"moves.example" "pq" "stays.example" "pq" "naps.example" "pq"})
        (let [r (run env "drill")]
          (check "the drill passes: 9 documents, lost and found" (and (zero? (:exit r)) (str/includes? (:out r) "9 documents, lost and found")))
          (when-not (zero? (:exit r)) (println (:out r) (:err r))))
        (check "only the host that really changed is named"
               (= "2026-12-21  moves.example (hybrid): classical -> pq" (str/trim (:out (run env "changes")))))
        (run env "drop")
        (check "loading with no files fails" (= 1 (:exit (run (assoc env "PQ_HISTORY" (str d "/none")) "load"))))))))
(System/exit (if (zero? @failures) 0 1))

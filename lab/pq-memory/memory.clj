#!/usr/bin/env bb
;; FIDI: a quantum-ready software suite by Qimono (TM)
;; Copyright (C) 2026 Albert Gruning
;; SPDX-License-Identifier: AGPL-3.0-or-later
;;
;; The memory of the post-quantum probe: which host changed, and when.
;; The files in history/ are the truth. MongoDB is a copy that we can lose.
;; Explained in wiki/pq-memory.md.
;;
;;   bb memory.clj collect   GitHub artifacts -> history/, one file for each day
;;   bb memory.clj up        start MongoDB in a container with no network
;;   bb memory.clj load      history/ -> MongoDB, safe to repeat
;;   bb memory.clj changes   which hosts changed their answer
;;   bb memory.clj drop      delete the database
;;   bb memory.clj drill     load, drop, load again, and compare
;;   bb memory.clj down      remove the container
(ns memory
  (:require [babashka.fs :as fs]
            [babashka.process :as p]
            [cheshire.core :as json]
            [clojure.data.csv :as csv]
            [clojure.java.io :as io]
            [clojure.string :as str]))

(def here (fs/parent (fs/absolutize *file*)))
(def history (or (System/getenv "PQ_HISTORY") (str (fs/path here "history"))))
(def db (or (System/getenv "PQ_DB") "fidi"))
(def container "fidi-pq-memory")
(def image "docker.io/library/mongo:8.0")
(def repo (or (System/getenv "GITHUB_REPOSITORY") "qimono-repos/fidi"))

;; The header of fidi-pq-probe (CSV_HEADER in rust/pq-probe/src/lib.rs).
(def columns ["host" "status" "group" "signature" "detail" "tested_at"
              "mode" "handshake_ms" "cert_check"])

(defn fail [& words]
  (binding [*out* *err*] (println (apply str "pq-memory: " words)))
  (System/exit 1))

;; --- files ---------------------------------------------------------------

(defn read-csv
  "Rows as maps. The first probe wrote six columns and only hybrid mode."
  [file]
  (with-open [r (io/reader (str file))]
    (let [[header & rows] (csv/read-csv r)]
      (when-not (every? (set header) ["host" "status" "tested_at"])
        (fail file " has no host, status and tested_at columns"))
      (mapv #(merge {"mode" "hybrid"} (zipmap header %)) rows))))

(defn write-day! [file rows]
  (fs/create-dirs (fs/parent file))
  (with-open [w (io/writer (str file))]
    (csv/write-csv w (cons columns (for [r rows] (map #(get r % "") columns))))))

(defn probe-files
  "The Rust probe's files. Before it existed, the one from OpenSSL."
  [dir]
  (let [rust (filter fs/exists? [(fs/path dir "rust" "pq-probe.csv")
                                 (fs/path dir "rust" "pq-probe-pure.csv")])]
    (or (seq rust) (filter fs/exists? [(fs/path dir "pq-probe.csv")]))))

;; --- collect -------------------------------------------------------------

(defn artifacts
  "The first artifact of each UTC day, from trunk of this repository only.
  A fork can also call its branch trunk, so the repository is compared too."
  []
  (->> (p/shell {:out :string} "gh" "api" "--paginate"
                (str "repos/" repo "/actions/artifacts?name=pq-whitelist&per_page=100")
                "--jq" ".artifacts[] | select(.expired | not) | select(.workflow_run.head_branch == \"trunk\") | select(.workflow_run.head_repository_id == .workflow_run.repository_id) | {id, created_at}")
       :out str/split-lines (remove str/blank?) (map #(json/parse-string % true))
       (sort-by :created_at)
       (group-by #(subs (:created_at %) 0 10))
       (map (fn [[day xs]] [day (:id (first xs))]))
       (sort-by first)))

(defn collect! []
  (doseq [[day id] (artifacts)
          :let [target (fs/path history (str day ".csv"))]
          :when (not (fs/exists? target))]
    (fs/with-temp-dir [d {}]
      (let [zip (fs/file d "a.zip")]
        (p/shell {:out zip} "gh" "api" (str "repos/" repo "/actions/artifacts/" id "/zip"))
        (fs/unzip zip (fs/path d "x"))
        (if-let [rows (seq (mapcat read-csv (probe-files (fs/path d "x"))))]
          (do (write-day! target rows)
              (println day (count rows) "results"))
          (println day "skipped: the artifact holds no results"))))))

;; --- MongoDB -------------------------------------------------------------

(defn mongo
  "Runs a MongoDB tool inside the container. The database has no open port."
  [opts & args]
  (let [r (apply p/shell (merge {:out :string :err :string :continue true} opts)
                 "docker" "exec" "-i" container args)]
    (when-not (zero? (:exit r)) (fail (first args) " failed\n" (:out r) (:err r)))
    (:out r)))

(defn query
  "JavaScript in, data out."
  [js]
  (-> (mongo {} "mongosh" "--quiet" db "--eval" (str "print(EJSON.stringify(" js "))"))
      (json/parse-string true)))

(defn total [] (query "db.probes.countDocuments({})"))

(defn up! []
  (when-not (str/blank? (:out (p/shell {:out :string} "docker" "ps" "-aq" "-f" (str "name=^" container "$"))))
    (fail "the container already exists. To start again: bb memory.clj down"))
  (p/shell "docker" "run" "-d" "--name" container "--network" "none" image)
  (loop [n 60]
    (let [r (p/shell {:out :string :err :string :continue true}
                     "docker" "exec" container "mongosh" "--quiet" "--eval" "db.runCommand({ping: 1}).ok")]
      (cond (zero? (:exit r)) (println "MongoDB answers")
            (zero? n) (fail "MongoDB did not answer in a minute")
            :else (do (Thread/sleep 1000) (recur (dec n)))))))

(defn document
  "The _id says what the row is, so loading it twice changes nothing."
  [{:strs [host mode tested_at handshake_ms] :as row}]
  (cond-> (into {:_id (str/join "|" [host mode tested_at])
                 :at {"$date" tested_at}}
                (for [k ["host" "mode" "status" "group" "signature" "detail" "cert_check"]
                      :let [v (get row k)] :when (not (str/blank? v))]
                  [k v]))
    (not (str/blank? handshake_ms)) (assoc :handshake_ms (parse-long handshake_ms))))

(defn load! []
  (let [files (sort (map str (fs/glob history "*.csv")))]
    (when (empty? files) (fail "no files in " history ". First: bb memory.clj collect"))
    (mongo {:in (str/join "\n" (map (comp json/generate-string document) (mapcat read-csv files)))}
           "mongoimport" "--quiet" "--db" db "--collection" "probes" "--mode" "upsert")
    (println (count files) "files," (total) "documents")))

;; A host that was down gave no answer, so it is left out before comparing.
(def changes-pipeline
  "[{$match: {status: {$ne: 'down'}}},
    {$setWindowFields: {partitionBy: {host: '$host', mode: '$mode'}, sortBy: {at: 1},
                        output: {before: {$shift: {output: '$status', by: -1}}}}},
    {$match: {before: {$ne: null}, $expr: {$ne: ['$before', '$status']}}},
    {$sort: {at: 1, host: 1, mode: 1}},
    {$project: {_id: 0, host: 1, mode: 1, before: 1, status: 1,
                day: {$dateToString: {date: '$at', format: '%Y-%m-%d'}}}}]")

(defn changes [] (query (str "db.probes.aggregate(" changes-pipeline ").toArray()")))

(defn show-changes []
  (if-let [cs (seq (changes))]
    (doseq [{:keys [day host mode before status]} cs]
      (println (str day "  " host " (" mode "): " before " -> " status)))
    (println "No host changed its answer.")))

(defn drop! [] (query "db.dropDatabase()") (println "Database" db "deleted"))

(defn drill! []
  (load!)
  (let [n (total) cs (changes)]
    (load!)
    (when-not (= n (total)) (fail "loading twice made copies"))
    (drop!)
    (when-not (zero? (total)) (fail "the database is still there"))
    (load!)
    (when-not (= [n cs] [(total) (changes)]) (fail "the restored database is different"))
    (println "Drill passed:" n "documents, lost and found")))

(when (= *file* (System/getProperty "babashka.file"))
  (case (first *command-line-args*)
    "collect" (collect!)
    "up" (up!)
    "load" (load!)
    "changes" (show-changes)
    "drop" (drop!)
    "drill" (drill!)
    "down" (p/shell "docker" "rm" "-f" "-v" container)
    (fail "use collect, up, load, changes, drop, drill or down")))

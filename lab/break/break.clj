#!/usr/bin/env bb
;; break: run old and new code against many versions of a package, on this
;; machine, and write down what exploded.
;;
;;   bb lab/break/break.clj lab/break/probes/qiskit.edn --machine yoga-arm64-windows
;;   bb lab/break/break.clj lab/break/probes/qiskit.edn --installer pip --python 3.12
;;
;; Every version gets its own throwaway environment, so nothing on the machine
;; changes. Works on Linux, macOS and Windows. Needs bb, and uv or Python.
(require '[babashka.fs :as fs] '[babashka.process :as p] '[cheshire.core :as json]
         '[clojure.edn :as edn] '[clojure.string :as str])

(def opts (into {} (map vec (partition 2 (rest *command-line-args*)))))
(def spec (edn/read-string (slurp (first *command-line-args*))))
(def installer (get opts "--installer" "uv"))
(def python (get opts "--python" "3.12"))
(def windows? (str/includes? (str/lower-case (System/getProperty "os.name")) "windows"))

;; Runs inside each environment. Prints one JSON line.
(def runner "
import json, platform, sys, warnings
warnings.simplefilter('ignore')
out = {}
for name, code in json.load(open(sys.argv[1])):
    try:
        exec(code, {})
        out[name] = 'ok'
    except Exception as e:
        out[name] = type(e).__name__ + ': ' + str(e).splitlines()[0].split(' (/')[0].split(' (C:')[0][:140]
print('RESULT' + json.dumps({'out': out, 'python': platform.python_version(), 'platform': platform.platform(), 'machine': platform.machine()}))
")

(defn sh [& cmd] (apply p/sh {:out :string :err :string} (map str cmd)))

(defn run-version [dir v]
  (let [pkg (str (:package spec) "==" v)
        run (str (fs/path dir "run.py")) probes (str (fs/path dir "probes.json"))
        r (if (= installer "uv")
            (sh "uv" "run" "-q" "--no-project" "--python" python "--with" pkg "python" run probes)
            (let [venv (fs/path dir (str "venv-" v))
                  py (fs/path venv (if windows? "Scripts/python.exe" "bin/python"))
                  made (if windows? (sh "py" (str "-" python) "-m" "venv" venv) (sh (str "python" python) "-m" "venv" venv))
                  inst (when (zero? (:exit made)) (sh py "-m" "pip" "install" "-q" pkg))]
              (cond (not (zero? (:exit made))) made
                    (not (zero? (:exit inst))) inst
                    :else (sh py run probes))))
        line (first (filter #(str/starts-with? % "RESULT") (str/split-lines (:out r))))]
    (binding [*out* *err*] (println v (if line "ran" "did not install or start")))
    (if line
      (json/parse-string (subs line 6))
      {"broken" (or (last (remove str/blank? (str/split-lines (str (:err r) (:out r))))) "no output")})))

(fs/with-temp-dir [dir {}]
  (spit (str (fs/path dir "run.py")) runner)
  (spit (str (fs/path dir "probes.json")) (json/generate-string (:probes spec)))
  (let [vs (:versions spec)
        res (into {} (for [v vs] [v (run-version dir v)]))
        ran (first (remove #(get % "broken") (vals res)))
        machine (get opts "--machine" "unnamed")
        file (str "lab/break/results/" (:package spec) "--" machine "--" installer ".md")
        cell (fn [n v] (let [r (res v)] (cond (get r "broken") "none" (= "ok" (get-in r ["out" n])) "ok" :else "**X**")))]
    (when-not ran (println "nothing ran on this machine:" (pr-str res)) (System/exit 1))
    (spit file
          (str "# " (:package spec) " on " machine ", installed with " installer "\n\n"
               "Written by `lab/break/break.clj`, not by hand. " (java.time.LocalDate/now (java.time.ZoneId/of "America/Paramaribo")) ".\n\n"
               "- Platform: `" (get ran "platform") "`, `" (get ran "machine") "`\n- Python: " (get ran "python") "\n\n"
               "**X** means that the line fails. `none` means that this version did not install or start here.\n\n"
               "| Code | " (str/join " | " vs) " |\n|---|" (str/join (repeat (count vs) "---|")) "\n"
               (str/join (for [[n] (:probes spec)] (str "| `" n "` | " (str/join " | " (map #(cell n %) vs)) " |\n")))
               "\n## The exact errors\n\n"
               (str/join (for [[n] (:probes spec)
                               :let [bad (first (for [v (reverse vs) :let [e (get-in res [v "out" n])] :when (and e (not= e "ok"))] [v e]))]
                               :when bad]
                           (str "- `" n "`, in " (first bad) ": `" (second bad) "`\n")))
               (when-let [b (seq (filter #(get (val %) "broken") res))]
                 (str "\n## Versions that did not run\n\n" (str/join (for [v vs :when (get-in res [v "broken"])] (str "- " v ": `" (get-in res [v "broken"]) "`\n")))))))
    (println "wrote" file)))

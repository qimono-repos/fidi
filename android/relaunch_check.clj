;; Utility for ZUMI-005 AC0: does the app start again after it was closed?
;;
;; Why it exists: "it did not start" can mean four different things (a crash,
;; a start too slow to wait for, a window that never reaches the front, or a
;; launcher that never asked). Each one has another fix, so this script closes
;; the app in two ways, starts it again in two ways, and names what it saw.
;;
;; Use, inside the ZUMI shell (cd android && nix develop), app installed:
;;   clojure -M relaunch_check.clj [adb-serial] [application-id]
;;
;; Only clojure.core libraries, so it needs no deps.edn and no download.
(ns relaunch-check
  (:require [clojure.java.io :as io]
            [clojure.java.shell :as shell]
            [clojure.string :as str]))

(def default-app "com.example.cljd_baza")

;; A cold debug start on a watch is slow; judging too early would turn
;; "slow" into "broken".
(def settle-ms (parse-long (or (System/getenv "SETTLE_MS") "15000")))

(defn fail [& message]
  (binding [*out* *err*] (println (apply str "FAIL: " message)))
  (shutdown-agents)
  (System/exit 1))

(defn adb [serial & args]
  (let [{:keys [exit out err]} (apply shell/sh "adb" "-s" serial args)]
    (when (str/includes? (str err) "device offline")
      (fail "the watch is offline. Turn Wireless debugging off and on, then retry."))
    {:exit exit :out (str/trim (str out "\n" err))}))

(defn sh-out [serial & args] (:out (apply adb serial "shell" args)))

(defn pick-serial [wanted]
  (let [online (->> (str/split-lines (:out (shell/sh "adb" "devices")))
                    (map #(str/split % #"\t"))
                    (filter #(= "device" (second %)))
                    (mapv first))]
    (cond
      wanted (if (some #{wanted} online) wanted (fail wanted " is not online: " online))
      (= 1 (count online)) (first online)
      (empty? online) (fail "no watch online. See wiki/pair-wear-os-watch.md.")
      :else (fail "several devices online, pass one serial: " online))))

(defn verdict
  "Names what a start did, from what Android reports afterwards."
  [{:keys [crashed? pid top?]}]
  (cond
    crashed? :crashed
    (and pid top?) :started
    pid :running-but-not-in-front
    :else :no-process))

(defn crash-in? [app log]
  (boolean (or (re-find (re-pattern (str "Process: " (java.util.regex.Pattern/quote app) "\\b")) log)
               (re-find (re-pattern (str ">>> " (java.util.regex.Pattern/quote app) " <<<")) log)
               (re-find (re-pattern (str "ANR in " (java.util.regex.Pattern/quote app) "\\b")) log))))

(defn interesting [app log]
  (->> (str/split-lines log)
       (filter #(or (str/includes? % app)
                    (re-find #"(?i)AndroidRuntime|FATAL|flutter|lowmemorykiller|F DEBUG" %)))
       (take-last 40)))

(defn save-screenshot! [serial file]
  (let [{:keys [exit out]} (shell/sh "adb" "-s" serial "exec-out" "screencap" "-p"
                                     :out-enc :bytes)]
    (when (zero? exit)
      (with-open [o (io/output-stream file)] (.write o ^bytes out)))))

(defn close-app! [serial app how]
  (case how
    :back (sh-out serial "input" "keyevent" "KEYCODE_BACK")
    :force-stop (sh-out serial "am" "force-stop" app))
  (Thread/sleep 2000))

(defn start-app! [component serial how]
  (case how
    ;; Same intent and flags as a launcher (NEW_TASK | RESET_TASK_IF_NEEDED).
    :intent (sh-out serial "am" "start" "-W" "-a" "android.intent.action.MAIN"
                    "-c" "android.intent.category.LAUNCHER" "-f" "0x10200000"
                    "-n" component)
    :tap (do (print "  Now open the app from the watch's app list, then press Enter: ")
             (flush)
             (read-line)
             "opened by hand")))

(defn one-round! [{:keys [serial app component dir]} close start]
  (let [label (str (name close) "-then-" (name start))]
    (println (str "\n== " label))
    (sh-out serial "input" "keyevent" "KEYCODE_WAKEUP")
    ;; Start from an open app, otherwise there is nothing to close.
    (start-app! component serial :intent)
    (Thread/sleep settle-ms)
    (close-app! serial app close)
    (let [since (sh-out serial "date" "+%Y-%m-%d\\ %H:%M:%S.000")
          started (start-app! component serial start)
          _ (Thread/sleep settle-ms)
          pid (re-find #"^\d+" (sh-out serial "pidof" app))
          top (sh-out serial "dumpsys" "activity" "activities")
          top? (boolean (some #(and (re-find #"(?i)topResumedActivity|mResumedActivity" %)
                                    (str/includes? % (str app "/")))
                              (str/split-lines top)))
          log (:out (adb serial "logcat" "-d" "-b" "main,system,crash" "-T" since))
          result (verdict {:crashed? (crash-in? app log) :pid pid :top? top?})]
      (spit (io/file dir (str label ".log")) log)
      (save-screenshot! serial (io/file dir (str label ".png")))
      (println "  result:" (name result)
               (or (some->> (re-find #"TotalTime: (\d+)" started) second (format "(first frame window after %s ms)")) ""))
      (when (not= :started result)
        (run! #(println "   " %) (interesting app log)))
      [label result])))

(defn -main [& [wanted app]]
  (let [app (or app default-app)
        serial (pick-serial wanted)
        package (sh-out serial "dumpsys" "package" app)
        component (last (str/split-lines
                         (sh-out serial "cmd" "package" "resolve-activity" "--brief"
                                 "-a" "android.intent.action.MAIN"
                                 "-c" "android.intent.category.LAUNCHER" app)))
        build (if (re-find #"(?:pkgFlags|flags)=\[[^\]]*\bDEBUGGABLE\b" package) "debug" "release-or-profile")
        dir (io/file ".." "baza" "build" "relaunch" build)]
    (when-not (str/includes? package (str "Package [" app "]"))
      (fail app " is not installed on the watch."))
    (when-not (str/starts-with? (str component) (str app "/"))
      (fail "the app has no launcher activity, Android answered: " component))
    (.mkdirs dir)
    (println "Watch:" (sh-out serial "getprop" "ro.product.model")
             "| Android" (sh-out serial "getprop" "ro.build.version.release")
             "| build:" build "|" component)
    (let [ctx {:serial serial :app app :component component :dir dir}
          results (vec (for [close [:back :force-stop] start [:intent :tap]]
                         (one-round! ctx close start)))]
      (println "\n== Summary," build "build")
      (doseq [[label result] results] (println (format "  %-26s %s" label (name result))))
      (println "Full logs and screenshots:" (.getCanonicalPath dir))
      (shutdown-agents)
      (System/exit (if (every? #(= :started (second %)) results) 0 1)))))

;; Tests load this file with -Drelaunch.check.load-only=true.
(when-not (System/getProperty "relaunch.check.load-only")
  (apply -main *command-line-args*))

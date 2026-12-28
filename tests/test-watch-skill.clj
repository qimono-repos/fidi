;; bb tests/test-watch-skill.clj
;; Simulated adb plus real sockets: every STATE of skills/watch-connect.
(require '[babashka.fs :as fs] '[babashka.process :as p] '[clojure.string :as str])
(def script "skills/watch-connect/scripts/watch.clj")
(def bb (or (System/getenv "BB") "bb"))
(defn run [devices & args]
  (fs/with-temp-dir [d {}]
    (when devices
      (let [f (str (fs/path d "adb"))]
        (spit f (str "#!/bin/sh\ncase \"$*\" in\n version) echo ok;;\n devices) printf 'List of devices attached\\n" devices "';;\n"
                     " *watch-1*getprop*) echo nosdcard,watch;;\n *getprop*) echo nosdcard;;\nesac\n"))
        (.setExecutable (java.io.File. f) true)))
    (let [r (apply p/sh {:out :string :err :string :extra-env {"PATH" (if devices (str d ":/usr/bin:/bin") (str d))}} bb script args)]
      [(second (re-find #"STATE: (\S+)" (:out r))) (:exit r) (str (:out r) (:err r))])))
(def server (java.net.ServerSocket. 0))
(def open (str (.getLocalPort server)))
(def closed (let [s (java.net.ServerSocket. 0) n (.getLocalPort s)] (.close s) (str n)))
;; A listener whose queue is full does not answer, like a watch that packets cannot reach.
(def deaf (java.net.ServerSocket. 0 1))
(def silent (str (.getLocalPort deaf)))
(def fillers (doall (for [_ (range 6)]
                      (let [c (java.nio.channels.SocketChannel/open)]
                        (.configureBlocking c false)
                        (.connect c (java.net.InetSocketAddress. "127.0.0.1" (.getLocalPort deaf))) c))))
(def cases
  [["port 430041, from the real case" "misread" "" ["--ip" "192.168.1.236" "--port" "430041"]]
   ["bad address" "misread" "" ["--ip" "192.168.1.999" "--port" "40049"]]
   ["short code" "misread" "" ["--ip" "127.0.0.1" "--pair-port" open "--code" "12345"]]
   ["no adb" "no-adb" nil []]
   ["watch connected" "connected" "watch-1\\tdevice\\n" []]
   ["only a phone connected" "need-address" "phone-1\\tdevice\\n" []]
   ["unauthorized" "unauthorized" "x\\tunauthorized\\n" []]
   ["offline" "offline" "172.20.10.2:5\\toffline\\n" ["--ip" "172.20.10.2" "--port" "40049"]]
   ["nothing known" "need-address" "" []]
   ["address, no port" "need-address" "" ["--ip" "127.0.0.1"]]
   ["closed port" "stale-port" "" ["--ip" "127.0.0.1" "--port" closed]]
   ["connect port open" "ready-to-connect" "" ["--ip" "127.0.0.1" "--port" open]]
   ["pairing port open" "ready-to-pair" "" ["--ip" "127.0.0.1" "--pair-port" open "--code" "097393"]]
   ["nothing answers" "network" "" ["--ip" "127.0.0.1" "--port" silent]]
   ["closed port, read twice" "network" "" ["--ip" "127.0.0.1" "--port" closed "--reread" "yes"]]])
(def bad (atom 0))
(doseq [[label want devices args] cases
        :let [[got exit out] (apply run devices args)
              ok (and (= got want) (= exit (if (= want "connected") 0 1)))]]
  (when-not ok (swap! bad inc) (println out))
  (println (if ok "ok  " "FAIL") label "->" got))
(println (- (count cases) @bad) "of" (count cases) "pass")
(System/exit @bad)

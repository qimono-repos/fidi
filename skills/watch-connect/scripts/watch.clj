#!/usr/bin/env bb
;; watch: find out why a Wear OS watch does not connect, and print ONE next step.
;;
;;   bb watch.clj                                   what does adb see now?
;;   bb watch.clj --ip 172.20.10.2 --port 40049     check the connect address
;;   bb watch.clj --ip 172.20.10.2 --pair-port 37577 --code 097393
;;   add --reread yes after the person has read the same screen a second time
;;
;; Why a program and not only text: the diagnosis is a decision table, so a small
;; model, or none, can follow it. It changes nothing: it only looks, and prints
;; the command to run next. Exit 0 means that the watch is connected.
(require '[babashka.process :as p] '[clojure.string :as str])
(import '[java.net InetSocketAddress Socket ConnectException])

(def opts (into {} (map vec (partition 2 *command-line-args*))))
(def ip (get opts "--ip"))
(def port (get opts "--port"))
(def pair-port (get opts "--pair-port"))
(def code (get opts "--code"))
(def reread? (get opts "--reread"))

(defn finish [state why run say]
  (println (str "STATE: " state))
  (println (str "WHY:   " why))
  (when run (println (str "RUN:   " run)))
  (when say (println (str "SAY:   " say)))
  (System/exit (if (= state "connected") 0 1)))

(defn adb [& args]
  (try (let [r (apply p/sh {:out :string :err :string} "adb" args)]
         (str (:out r) (:err r)))
       (catch java.io.IOException _ nil)))

(defn ip? [s] (and (re-matches #"\d{1,3}(\.\d{1,3}){3}" s)
                   (every? #(<= 0 (parse-long %) 255) (str/split s #"\."))))
(defn port? [s] (and (re-matches #"\d{1,6}" s) (<= 1 (parse-long s) 65535)))

(defn probe
  "One TCP connection. :refused usually means that the watch answered on a closed
  port. Some firewalls refuse too, so a second refusal counts as a network problem."
  [host prt]
  (try (with-open [s (Socket.)]
         (.connect s (InetSocketAddress. ^String host (int (parse-long prt))) 4000)
         :open)
       (catch ConnectException e
         (if (str/includes? (str/lower-case (str (.getMessage e))) "refused") :refused :unreachable))
       (catch java.io.IOException _ :unreachable)))

(defn devices []
  (for [line (rest (drop-while #(not (str/starts-with? % "List of devices")) (str/split-lines (or (adb "devices") ""))))
        :let [[serial state] (str/split (str/trim line) #"\s+")] :when state]
    {:serial serial :state state}))

(defn watch? [serial]
  (str/includes? (or (adb "-s" serial "shell" "getprop" "ro.build.characteristics") "") "watch"))

;; 1. What a person read from a small screen. Check it before blaming the network.
(when (and ip (not (ip? ip)))
  (finish "misread" (str ip " is not an IP address.") nil
          "Please read me the IP address again, slowly. It is four numbers with dots between them."))
(doseq [[label v] [["port" port] ["pairing port" pair-port]] :when (and v (not (port? v)))]
  (finish "misread" (str "The " label " " v " cannot exist: ports stop at 65535.") nil
          "One digit is wrong. Please read me the digits after the colon again, one by one."))
(when (and code (not (re-matches #"\d{6}" code)))
  (finish "misread" "A pairing code has exactly 6 digits." nil
          "Please read me the 6 digits of the pairing code again, one by one."))

;; 2. The computer.
(when-not (adb "version")
  (finish "no-adb" "adb is not on PATH." "enter the project's dev shell first, then run this again" nil))

;; 3. What adb already sees.
(let [ds (devices)
      ready (first (filter #(and (= "device" (:state %)) (watch? (:serial %))) ds))
      mine (first (filter #(and ip (str/starts-with? (:serial %) (str ip ":"))) ds))
      waiting (first (filter #(= "unauthorized" (:state %)) ds))
      stale (if (= "offline" (:state mine)) mine (when-not ip (first (filter #(= "offline" (:state %)) ds))))]
  (cond
    ready (finish "connected" (str "adb is connected to the watch " (:serial ready) ".")
                  (str "flutter run -d " (:serial ready)) nil)
    waiting (finish "unauthorized" "A device waits for a person to allow this computer." nil
                    "Look at the watch: it should ask whether to allow debugging. Tap the option that allows it always. Tell me when the question is gone.")
    stale (finish "offline" "adb remembers an old address." (str "adb disconnect " (:serial stale))
                  "On the watch, turn Wireless debugging off and on again. Then read me the numbers under it: the address and the port.")))

;; 4. The network, tested with the address that the person read.
(when-not ip
  (finish "need-address" "adb sees no watch, and I have no address to test." nil
          "On the watch, open Settings, then Developer options, then Wireless debugging, and turn it on. Do not open Pair new device yet. Read me the numbers with dots, and the digits after the colon."))
(when-not (or port pair-port)
  (finish "need-address" "I have the address but no port." nil
          "On the same Wireless debugging screen, read me the digits after the colon."))

(let [target (or pair-port port)
      answer (probe ip target)
      result (if (and reread? (= answer :refused)) :unreachable answer)]
  (case result
    :unreachable
    (finish "network" (str "I cannot reach the watch at " ip ". Menus cannot fix this. The same Wi-Fi name is not enough.") nil
            "This is the network, not you. Please turn on your phone's hotspot, and join it with both the computer and the watch. Then open Wireless debugging again and read me the new address and port.")
    :refused
    (finish "stale-port" (str "Port " target " at " ip " is closed. Most likely the port is old. Next time, add --reread yes.") nil
            (if pair-port
              "The pairing screen probably closed. Please open Pair new device again, keep it open, and read me the new port and the new code."
              "The port changed. Please read me the digits after the colon on the Wireless debugging screen, not on the Pair new device screen."))
    :open
    (if pair-port
      (finish "ready-to-pair" "The pairing port is open."
              (str "adb pair " ip ":" pair-port " " (or code "CODE"))
              (if code "Keep that screen open for a few more seconds." "Now read me the 6 digit code, and keep that screen open."))
      (finish "ready-to-connect" "The connect port is open."
              (str "adb connect " ip ":" port)
              "If I still cannot connect after this, I will ask you to open Pair new device."))))

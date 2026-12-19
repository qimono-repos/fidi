;; wsl-arch user profile (Guix = rank 1). Pinned by channels-lock.scm.
;;
;;   guix package -m <pack>/guix/manifest.scm
;;
;; CRITICAL: `guix package -m` installs EXACTLY this list (replaces the
;; profile). Keep it complete. Flutter / Android SDK / babashka are NOT here:
;; Guix does not package them -> Nix devShell (../nix/flake.nix).

(specifications->manifest
 (list
  ;; Java, fleet policy: major 25 (ubuntu/README_JAVA_FOR_MOBILE.md).
  ;; Mirrors the frozen Windows reference JBR 25.0.3 by major version.
  "openjdk@25:jdk"

  ;; Clojure: language + official CLI (clj / clojure, deps.edn)
  "clojure"
  "clojure-tools"

  ;; Basics so Guix programs find locales and certs on the foreign distro
  "glibc-locales"
  "nss-certs"
  "git"))

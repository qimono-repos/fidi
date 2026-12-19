# Start in the Linux home, not the Windows one.
# `wsl` keeps the folder it was launched from; from a Windows profile root
# (C:\Users\<name>) that is /mnt/c/Users/<name>, which is slow 9P storage.
# Launching from any other folder (a project) keeps that folder.
if [[ $PWD == /mnt/c/Users/* && $PWD != /mnt/c/Users/*/* ]]; then
  cd ~
fi

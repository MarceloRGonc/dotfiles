alias g="git"
alias code="codium"

function dotfiles() {
    cd ~/dotfiles
}

function repos() {
    cd ~/Documents/code
}

# docker-start               starts Colima
# docker-start --kubernetes  starts Colima with a local Kubernetes cluster (k3s)
function docker-start() {
  if colima status >/dev/null 2>&1; then
    echo "Colima is already running."
    return 0
  fi

  local extra=()
  [[ "$1" == "--kubernetes" ]] && extra+=(--kubernetes)

  colima start \
    --arch aarch64 \
    --cpu "${COLIMA_CPU:-6}" \
    --memory "${COLIMA_MEMORY:-16}" \
    --disk "${COLIMA_DISK:-60}" \
    --vm-type vz --vz-rosetta \
    --mount "${HOME}:w" --mount-inotify \
    --ssh-agent \
    "${extra[@]}"
}

# Frees the disk space Docker uses: stopped containers, unused networks, unused
# images, build cache and unused volumes (their data is lost).
function docker-clean() {
  echo "Before:"
  docker system df
  echo
  echo "This removes stopped containers, unused networks, all unused images,"
  echo "the build cache and unused volumes. Volume data is lost."
  read -q "reply?Continue? [y/N] " || { echo; return 1; }
  echo

  docker system prune --all --force
  docker builder prune --all --force
  docker volume prune --all --force

  echo
  echo "After:"
  docker system df
}

function killport() {
    lsof -t -i tcp:$1 | xargs kill -9
}

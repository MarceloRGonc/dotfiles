alias g="git"

function dotfiles() {
    cd ~/dotfiles
}

function repos() {
    cd ~/Documents/code
}

function docker-start() {
    colima start --profile default --activate --arch aarch64 --cpu 6 --disk 60 --memory 16 --mount ${HOME}:w --mount-inotify --ssh-agent --vm-type vz --vz-rosetta --verbose
    # --kubernetes 
    docker rm -f portainer

    docker run -d -p 8001:8000 -p 9443:9443  -e ADMIN_USERNAME=admin -e ADMIN_PASSWORD=yourSecurePassword --name portainer --restart=always -v /var/run/docker.sock:/var/run/docker.sock -v portainer_data:/data portainer/portainer-ce:latest
}

function docker-clean(){
    echo y | docker system prune -a

    echo y | docker volume prune -a
}

function killport() {
    lsof -t -i tcp:$1 | xargs kill -9
}

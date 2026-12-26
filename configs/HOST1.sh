# HOST1 - Alpine Linux, access port on LEAF1
sudo ip link set eth0 up
sudo ip addr add 192.168.10.10/24 dev eth0
sudo ip route add default via 192.168.10.1

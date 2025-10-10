#!/bin/bash

mount -o remount,rw /

if [ -e /data/sbin/iptables-legacy ];
then
 echo "Already unpacked"
else
 dpkg-deb -x iptables_*.deb
 dpkg-deb -x libip4tc2*.deb
 dpkg-deb -x libip6tc2*.deb
 dpkg-deb -x libnftnl11_*.deb
 dpkg-deb -x libxtables-dev_*.deb
 dpkg-deb -x libxtables12_*.deb
 echo "export PATH=$PATH:/data/bin:/data/sbin" >> ~/.bashrc 
 mkdir -p /data/bin
 mkdir -p /data/sbin
 cp -f usr/bin/* /data/bin/
 cp -f usr/sbin/* /data/sbin/
fi


cp -f usr/lib/aarch64-linux-gnu/lib* /usr/lib/
cp -rf usr/lib/aarch64-linux-gnu /usr/lib


iptables-legacy-restore < /etc/iptables.d/rules.v4


#!/bin/sh

mkdir -p /data/logs

DTS=`date +'%Y-%m-%d_%H-%M'`
LOGN=/data/logs/usage_$DTS
LOG=$LOGN.log

du -hd2 /data > $LOG
ps ax > $LOGN.ps

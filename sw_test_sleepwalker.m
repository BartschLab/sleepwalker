% script to test sleepwalker functions


pathfile='data/csc_CA1_rest.ncs';

%%  check
% run ripple detection
% set some custom settings for analysis here 
%(see all options in sw_test_ripple_detection.m)
optr=[];
optr.filterband=[130 250];
optr.detect='ripple';
[optr, rip, rstats, rfh] = sw_run_ripple_LFP(pathfile,optr);

%% run spindle
opts=[];
opts.detect='spindle';
[opts, spin, sstats, sfh] = sw_run_spindle_LFP(pathfile,opts);

%% run delta detection
optd=[];
optd.detect='delta';
[optd,del,opt,dstats,dfh] = sw_run_delta_LFP(pathfile);






% script to test test sleepwalker functions


%%  check path and dependencies
% find dir name sleepwalker
% check data dir and files



%% LFP check
% run ripple detection
% set custom settings for analysis here (see all options in
% run_ripple_LFP.m)
clear opt;
optr.filterband=[130 250];
optr.detect='ripple';
% run with standard parameter settings
[optr, rip, stats, fh] = sw_run_ripple_LFP('data/csc_CA1_rest.ncs',optr);


%% run spindle
opts.detect='spindle';
[opts, spin, stats, fh] = sw_run_spindle_LFP('data/csc_PrL_rest.ncs',opts);


%% run delta detection

[optd,del,opt,fh] = sw_run_delta_LFP('data/csc_PrL_rest.ncs');






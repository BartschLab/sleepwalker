% script to test sleepwalker functions

%%  check path and dependencies
% find dir name sleepwalker
% check test data dir and files



%%  check
% run ripple detection
% set some custom settings for analysis here 
%(see all options in sw_test_ripple_detection.m)
optr=[];
optr.filterband=[130 250];
optr.detect='ripple';

%% run ripple
[optr, rip, stats, fh] = sw_run_ripple_LFP('data/csc_CA1_rest.ncs',optr);



%% run spindle
opts=[];
opts.detect='spindle';
[opts, spin, stats, fh] = sw_run_spindle_LFP('data/csc_PrL_rest.ncs',opts);




%% run delta detection
optd=[];
optd.detect='delta';
[optd,del,opt,stats,fh] = sw_run_delta_LFP('data/csc_PrL_rest.ncs');






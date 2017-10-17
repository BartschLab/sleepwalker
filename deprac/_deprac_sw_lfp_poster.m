% run analysis for sleepwalker poster
% with lfp_sleep_events
clear all

lfp_sleep_events ({'data\'}, {'csc_PrL_rest.ncs'}, {'csc_CA1_rest.ncs'},[0 0 1]);

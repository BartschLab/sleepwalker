sc = sw_import_scoring_h (sc_fn, opt)
% funtion to import socrign fiels directly into sleepwalker 





%%formats: 
% luna txt files: 

sc0 = readtable (sc_fn)

sc=struct;
sc.id = sc0.ID{1};
sc.clocktime  = sc0.CLOCK_TIME;
sc.mins  = sc0.MINS;
sc.stage= sc0.STAGE;
sc.stage_no= sc0.STAGE_N;


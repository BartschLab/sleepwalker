function [opt,delta,stats,fh] = sw_run_slow_LFP(varargin)
% [rip] = run_ripple_LFP(dat, opt)
% top level function to perform ripple detection 
% inputs: 
%        dat -  data input which can be either
%               1) string with path/file.dat or
%               2) a data structure with the following fields:
%                   dat.csc, dat.


%% check inputs
if nargin<1
   eval  ( [ 'help run_slow_LFP' ]) 
   error ( 'sleepwalker error : no arguments for run_slow LFP! \n   Check the .m-file header for help!' )
   
elseif nargin<2
    dat=varargin{1};
    opt=struct;
elseif nargin==2
    dat=varargin{1};
    opt=varargin{2};
else
    eval  ( [ 'help run_slow_LFP' ]) 
    error ( ' sleepwalker error: wrong number of arguments for run_slow_LFP! \n   Check the .m-file header for help!')  
end

    
    
%% default values
%check options  set to standard values if not set:
opt0  =     {'detect',   'delta';     % detect slow wave/delta events
            'verbose',   1;           % verbose on|off [0|1]; eg: opt.verbose=0;
            'again',     0;           % do data filtering, rectifcation and zscoring again
            'load',      0;           % load previously filtered/rectified raw data? [0|1]; eg opt.load=1;
            'save',      1;           % save filtered/rectified to speed up repeated analysis? [0|1]; eg opt.load=1;
            'reFs',      100;         % sampling rate to downsample to;  eg opt.reFs=500;
            'filetype',  'ncs';       % data type
            'filterband',[0.5 4];     % bandpass filter edges
            'plt',       1;           % generate summary figure and print pdf [0|1]
            'pltwin'     1;
            'startind',  1;
            'localwin',  0.5;         % window to find beginning and end of event with local threshold
            'minlen',    0.25;        % min length of slow wave/delta in sec
            'maxlen',    3;           % max length of slow wave/delta in sec
            'mingap',    0.5;           % min gap to seperate slow wave/delta
            'minamp',    50;          % min amplitude for slow wave/delta events in uV
            'maxamp',    1500;        % max amplitude for slow wave/delta events in uV
            'detectlim', 3.5;         % detection limit in signal sd
            'startendlim', 1.5;       % start/end limit for start/end times in signal sd
            'noiselim',   50;         % exclude all signal with sd >= noiselim  
            'smoothenv', [0 0];       % apply moving_average to power envelope? yes|no nsamples [0|1 10]
            'ts',        [];          % limit data to ts range 
            'lenbin', 0:0.1:3;
            'ampbin', 0:50:1500;
            'freqbin', [0:0.2:5]};        
                 
for i=1:length(opt0)
    if ~(isfield(opt ,opt0{i,1}))
        opt.( opt0{i,1} ) = opt0{i,2};
        disp([ '   > field opt.' opt0{i,1} ' not set! Using standard value: ' num2str(opt0{i,2})])
    end
end
% some other settings:
pltwin=0.2;    % size of the plotting window in verbose mode
locthrwin=0.1; %  local threshold window


%% load data
datfields={'csc','ts','fs'};
if  ischar(dat)
    % string input : load from file
    [opt.pat, opt.fn, opt.ext] = fileparts(dat);
    opt.pat=[opt.pat '\'];
    [dat] = sw_load_LFP(opt) ;    
else 
    % direct data input: check struct with fields csc, ts, fs
    for i=1:length(datfields)
        if ~isfield(dat,datfields{i})
            error( [ '  > dat is missing field ' datfields{i} ])
        else
            if isempty(dat.datfields{i})
                error( ['  > dat.' datfields{i} ' is empty!' ])
            end
        end
    end
    opt.pat = [pwd '\'];
    opt.fn  = '';
    opt.ext = '';
    disp ('  > using working directory to save results!' )
    
end

% downsample data
[dat.csc,dat.ts,dat.fs]=sw_dsample_lfp(dat.csc,dat.ts,dat.fs,opt.reFs);


%% basic noise rejection
[opt.noise]=sw_simple_noise_rejection(dat, opt.noiselim, 0);



%% filter & envelope
[dat,opt]= sw_get_env(dat,opt);

%% run detections
[delta]=sw_detect_delta(dat,opt);

%% basic analysis 
[stats]=sw_get_stats(dat,delta,opt);

if opt.plt
%% mk summary figure
    [fh]= sw_plot_detection(dat,delta, stats,opt);
else
    fh=[];
end

% basic analysis & figure
%[fig] = sw_detect_ripple_analyse(rip);





end


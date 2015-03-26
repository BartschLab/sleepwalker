function [ rip ] = run_ripple_LFP( dat, opt )


%% dafault values
%check options  set to standard values if not set:
opt0  =     {'verbose',   0;           % vorbose off
            'load',      0;           % don't load previouslly rectified raw data
            'reFs',      1000;        % sampling rate to resample to
            'filetype',  'ncs';       % expect ncs file
            'filterband',[120 250];   % bandpass filter
            'plt',       1;           % generate summary figure and print pdf
            'minlen',    0.015;       % min length of ripple in sec
            'maxlen',    0.500;       % max length of ripple in sec
            'mingap',    0.100;       % min gap to seperate ripples
            'detectlim', 3.5;         % detection limit in signal sd
            'startendlim', 2;         % start/end limit for start/end times in signal sd
            'noiselim',   20;         % exclude all signal with sd >= noiselim  
            'smoothenv', [0 0];       % apply moving_average to power envelope
            'ts',        [];};        % limit data to ts range 
                 
for i=1:length(opt)
    if ~(isfield(opt ,opt0{i,1}))
        opt = setfield(opt, opt0{i,1} , opt0{i,2});
        disp([ '   > field opt.' opts0{i,1} ' not set! Using standard value: ' num2str(opt0{i,2})])
    end
end

% % opt.ts has to have values    
% if isfield(opt,'ts') && isempty(opt.ts)
%    error ('opt.ts must not be empty!' );
% end




%% some settings:
pltwin=0.2;    % size of the plotting window in verbose mode
locthrwin=0.1; %  local threshold window

% bins for final histograms
allres.lenbin=[0:0.005:0.2];
allres.ampbin=[0:10:300];
allres.freqbin=[120:5:250];



%%
% def dat fields
datfields={'csc','ts','fs','dn','fn'};


% load data
if  ischar(dat)
    % string input : load from file
    [file.pat, file.fn, file.ext] = fileparts(dat);
     file.pat=[file.pat '\'];
    
    
    [dat] = detect_load_LFP(file,opt) ;
    
elseif isarray(dat)
    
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
    
    
end

% filter & envelope
[env ]= detect_get_env(dat, 'ripple', 'save');

% run detections

[rip,cscx,csc,cts]=detect_ripple(env,opt);


% basic analysis & figure
[fig] = detect_ripple_analyse(rip);





end


function [dat,opt] = sw_load_scoring (dat, opt)
% beta version use with caution! some hardcoded params in here!
% function to add sleep scoring to sleepwalker dat structure
% sleep scoring come in many formats, this will likely to be customised
% this function can only import sleepsign scoring (rodents) for now


if isfield (opt,'sc_type')

    if strcmp (opt.sc_type , 'sleepsign')

        %% Set up the Import Options and import the data
        % get options durign intial setup, then hardcode optison for file
        % type
        %  txtopts0 = detectImportOptions(opt.sc_dnfn)

        txtopts = delimitedTextImportOptions("NumVariables", 4); %these optuions may have to be changed dependign on the specific file format
        
        % Specify range and delimiter
        txtopts.DataLines = [20, Inf]; %number of header lines to ignore!
        txtopts.Delimiter = ",";
        
        % Specify column names and types
        txtopts.VariableNames = ["Time", "EpochNo", "Stage", "FFTresult"];
        txtopts.VariableTypes = ["datetime", "double", "char", "double"];
        
        % Specify file level properties
        txtopts.ExtraColumnsRule = "ignore";
        txtopts.EmptyLineRule = "read";
        
        % Specify variable properties
        txtopts = setvaropts(txtopts, "Stage", "EmptyFieldRule", "auto");
        txtopts = setvaropts(txtopts, "Time", "InputFormat", "dd/MM/yyyy HH:mm:ss");
        
        % Import the data
        sc = readtable(opt.sc_dnfn, txtopts);
        
        sc.FFTresult=[];
    end

else
    error ('No scoring file type defined or field name wrong , use opt.sc_type=''sleepsign'' ')
end




%% use scoring table 
disp (unique(sc.Stage));

disp('-------------')
sc.Stage = replace(sc.Stage,'NR','N');
sc.Stage = replace(sc.Stage,'M','W*');
disp (unique(sc.Stage));

dat.scoring.stage  = sc.Stage;


% ignore the date part, as above
%tssc2=  datetime(sc.Time, 'InputFormat','dd/MM/yyyy HH:mm:ss') ;

dt_sc = seconds(sc.Time(2)- sc.Time(1));
scorend= height(sc.Time)*dt_sc;
eplims = 0:dt_sc:scorend;



%% then add sleep stage labels to every eeg/lfp sample in dat struct
[hist] = histcounts (dat.ts,eplims); %samples/epoch
samp_sc= repmat(sc.Stage',hist(1),1 ) ; 
samp_sc = reshape(samp_sc, [], 1);
samp_sc_no= zeros(size(samp_sc));

scores = {'W','N','R'}; % W=1 , N=2 , R=3
for i=1:3
    k = (strcmp(samp_sc ,scores{i}) | strcmp(samp_sc , [scores{i} '*']) ) ;
    samp_sc_no(k)= i;
end



dat.scoring.orig=sc;
dat.scoring.epoch = dt_sc;
dat.scoring.epochlimits = eplims;
dat.scoring.sample_sc=samp_sc;
dat.scoring.sample_sc_no=samp_sc_no;





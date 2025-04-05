% script to illustrate data import for animal EEG files
% exampel uses edf files genrated by SleepSign software
% data has multiple channels per file
clearvars;

% set directories
data_dir = 'mydatadir'; 
write_dir =  'myresultsdir';

channel_labels = {'F', 'P'};  % F = frontal, P = parietal

   
fn0 =dir([data_dir '*.edf']);
fn_eeg_all = {fn0.name}';


% here we assume that filenames have animal ids and session inforation. if
% not import thsi info data from other sources

ids =  unique( cellfun ( @(x) x(1:3), fn_eeg_all, 'UniformOutput', false ) );
env =  unique( cellfun ( @(x) x(5:7), fn_eeg_all, 'UniformOutput', false ) );
ses =  unique( cellfun ( @(x) x(9:11), fn_eeg_all, 'UniformOutput', false ) );

for i = 1:length(ids)  

    for s = 1:length(ses)
  
        dat=[];
        
        if ~any(strcmp(ids{i}, exclude))
        %if redo || ~exist([ write_dir ids{i} '_' env{1} '_' ses{s} '_EEG.mat'],'file')
              
             % load scoring first       
             fn_score =[ids{i} '_' env{i} '_BSL24_scoring.txt'];

             fid = fopen ([data_dir fn_score ]);
             disp(['opening ' fn_score])
             [hdr_score] =  textscan(fid,  '%s',19,'delimiter','\n');
             [dat_score] =  textscan(fid,  '%s %f %s %f','delimiter','\t');
 

            %% add scoring to data to tag events

            % save eeg as sleepwalker format
            
            %dat.csc = [ dat_eeg{2}' ; dat_eeg{3}' ; dat_eeg{4}'] ;
            k = find(contains(table2cell(ee_info.chmap2(:,2)), ids{i}));
            ch_list =table2cell( ee_info.chmap2(k,3:5) );
            
            fn_eeg = fn_eeg_all{i}(1:end-4);
              
            disp(['opening ' fn_eeg])


             opt.pat = data_dir;
             opt.fn  = fn_eeg;  
             opt.ext ='.edf';

           for j=1:2


              if any(strcmp (channel_labels{j}, ch_list))

                 opt.edf_chlab = channel_labels{j};
                 chno = find( strcmp (channel_labels{j}, ch_list)) ; 
                 opt.edf_chno= chno; 

                 dat0 = sw_load_LFP (opt);

                 dat.csc(j,:)=dat0.csc;
                 dat.ch_list{j}= channel_labels{j};

              end 
           end 
           dat.fs= dat0.fs;
           dat.ts= dat0.ts; 
           dat.info = dat0.info;

            
            % whats the amplification?
            % unit in header says V, unlikely...
            % this gives sensible, but small amplitudes in sw???       
            % min max Voltage = 1mV
 
            dat.csc = dat.csc .*1e3;
            %plot(dat.csc(1:1e6) .*1e3)
            
            %%   
%             disp (' reading timestamps')
%             ts0 = dat_eeg{1}'; 
%          
%             ts1 = cellfun( @(x) x(4:end),  ts0, 'UniformOutput' ,false) ;
%             ts2 = zeros (size(ts0));
%             % ignore the date part, ths is the day the script ran
%             ts2=  datetime(ts1, 'InputFormat','HH:mm:ss.SSS') ;
% 
%             dt = seconds( ts2(2)- ts2(1));
%           
%             dat.fs = 1/dt;
%             
%             dat.ts = linspace(0, length(dat.csc)./[dat.fs],length(dat.csc));
%             dat.ts_abs = ts2;
            
            
            %% add scoring 
            
            disp(' processing scoring ')
            
            disp (unique(dat_score{3}));
            dat.scoring.stage  = dat_score{3}';
            
            tssc0 = dat_score{1}';
            %tssc1 = cellfun( @(x) x(4:end),  tssc0, 'UniformOutput' ,false) ;
            %tssc2 = zeros (size(tssc0));
            
            % ignore the date part, as above
            tssc2=  datetime(tssc0, 'InputFormat','dd/MM/yy HH:mm:ss') ;

            dt_sc = seconds( tssc2(2)- tssc2(1));
          
             
            dat.scoring.epoch = dt_sc;
            scorend= length(tssc2)*dt_sc;
            dat.scoring.epochlimits = zeros (size (tssc2));
            dat.scoring.epochlimits = 0:dat.scoring.epoch:scorend;

          

            %dat.info.fn=fn_eeg;
            
            %dat.info.accessed=datestr(now);

            disp(' saving sw mat file ')


            save ([write_dir ids{i} '_' env{i} '.mat'],'dat')
            disp([ 'saved file:  ' ids{i} '  ' env{i} ])

         else
             disp(['file  ' ids{i} '_' env{i} '_BSL24.mat   already exists, skipping'])
        end


    end
end


%end 
%end 
%end



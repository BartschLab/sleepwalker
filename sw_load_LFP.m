function [dat] = sw_load_LFP (opt)
% [dat] = detect_load_LFP (opt)
%--------------------------------------------------------------------------
% function to load LFP data 
% add custom load routines as needed
% 
% inputs:  1)   structure opt with fields
%             opt.pat :  path to data file in string
%                         eg opt.pat='C:\data\';
%             opt.fn  :  filename in string 
%                         eg opt.fn='csc1';
%             opt.ext :  extension of file in string
%                         eg opt.ext='ncs';
%         
%         structure opt with fields (for Neuralynx data only):
%             opt.ts   :  pair of timestamps for limiting data load to time range 
%                         eg opt.ts=[1.36e6 2.34e6];
%
%             opt.filetype: string with fiel type indicator
%                          eg opt.filetype='ncs';
%                      
% outputs: 1) structure with fields
%             dat.csc  :   continuoulsy sampled channel data (signal)
%             dat.ts   :   time stamps for each csc sample
%             dat.fs   :   sampling frequency
%             (optional)
%             dat.info :   meta info on data
%
% (c) Ullrich Bartsch, University of Bristol 2014
% ubartsch(at)gmail.com
%% --------------------------------------------------------------------------
% if ~isfield(opt,'filetype') ||  isempty(opt.filetype)
%     error('   sw_detect_load_LFP  > opt has not field filetype or field is empty!')
% end

% possibiltiy to give whole file path in dn
% if ischar(dn)
%     [dn0,fn0,ext0] = fileparts(dn);
%     if ~isempty(ext0)
%         dn=[dn0 filesep]; fn=fn0; ext=ext0;
%     end
% elseif isstruct(dn)
%      dn=[opt.pat]; opt=dn.fn; ext=opt.ext;
% end
% 

 dn=opt.pat; fn=opt.fn; ext=opt.ext;
 

switch opt.ext 
    
    case '.mat'
        
        data=load ([dn  fn ext]);
        
        %change conversion factors field names etc here:
%         dat.csc=data.values*data.scale*1e6;
%         dat.cts=data.times;
%         dat.fs=1/data.interval;
%         
        dat.csc=data.csc0';
        dat.ts=data.cts';
        dat.fs=data.cFs;
        
        dat.info.fn=[dn  fn ext];
        dat.info.accessed=datestr(now);
        
   case '.ncs'
       
        if ~isempty(opt.ts)
           [dat.csc,dat.ts,dat.fs,dat.info] = load_csc([dn fn ext],'ts',opt.ts);
        else
           [dat.csc,dat.ts,dat.fs,dat.info] = load_csc([dn fn ext],'all');
        end
        dat.info.fn=[dn  fn ext];
        dat.info.accessed=datestr(now);
        
        
    case {'.occ4','.fro4'} %score files    
        
        % load datasets
        [dat.csc, dat.ts,dat.fs, dat.info] = import_SCORE_occ4_fro4_data([ dn fn ext],400);
        dat.info.fn=[dn  fn ext];
        dat.info.accessed=datestr(now);
        
        
%%     add custom load functions here, examples:
%             case 'abf'    
%                 https://uk.mathworks.com/matlabcentral/fileexchange/6190-abfload  
%                 [d,si]=abfload([file.pat file.fn file.ext]);
%                 dat.csc=d;
%                 dat.fs=round(1/si*1e6);
%                 dat.ts=0:si:(length(d)*si)-1;
%
%             case 'abf2'
%                 [dat.csc,dat.ts,dat.fs] = axon_get_cont_data([file.pat file.fn file.ext]);

 

end

%% check for correct orientation of data: we want row vectors
s=size(dat.csc);
if s(1)>s(2)
   dat.csc=dat.csc';
end    

s=size(dat.ts);
if s(1)>s(2)
   dat.ts=dat.ts';
end


disp(['    sw_load_LFP > loaded ' dat.info.fn   '!'])
  


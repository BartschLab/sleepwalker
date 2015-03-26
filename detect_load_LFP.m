function [dat] = detect_load_LFP (file, opt)
% [dat] = detect_load_LFP (file, opt, ftype)
%--------------------------------------------------------------------------
% function to load LFP/EEG data 
% add custom load routines as needed
% 
% inputs:  1) structure  with fields 
%             file.pat :  path to data file in string
%                         eg file.pat='C:\data\';
%             file.fn  :  filename in string 
%                         eg file.fn='csc1';
%             file.ext :  extension of file in string
%                         eg file.ext='ncs';
%         
%          2) structure opt with fields (for Neuralynx data only):
%             opt.ts   :  pair of timestamps for limiting data load to time range 
%                         eg opt.ts=[1.36e6 2.34e6];
%
%             opt.ftype:  string with fiel type indicator
%                         eg opt.ftype='ncs';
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

switch opt.ftype 
    
    case 'mat'
        
        data=load ([file.pat file.fn file.ext]);
        
        %change conversion factors field names etc here:
        dat.csc=data.values*data.scale*1e6;
        dat.cts=data.times;
        dat.fs=1/data.interval;
        
   case 'ncs'
       
        if isfield(opt,'ts')
           [dat.csc,dat.ts,dat.fs,dat.info] = load_csc([file.pat file.fn file.ext],'ts',opt.ts);
        else
           [dat.csc,dat.ts,dat.fs,dat.info] = load_csc([file.pat file.fn file.ext],'all');
        end
        
%%     add custom load functions here
%             case 'abf'    
%                 [d,dat.csc]=abfload([file.pat file.fn file.ext]);
%                 dat.fs=round(1/dat.csc*1e6);
%                 dat.ts=0:dat.csc:(length(d)*dat.csc)-1;
%
%             case 'abf2'
%                 [dat.csc,dat.ts,dat.fs] = axon_get_cont_data([file.pat file.fn file.ext]);

 

end

     
     
  


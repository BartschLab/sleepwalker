function [dat,opt ]= sw_get_slow_env(dat,opt)
% [env ]= detect_get_env(dat,opt)
%--------------------------------------------------------------------------
% function calculate the envelope from a filtered signal
% 
% inputs:  1) structure with fields
%             dat.csc  :   continuoulsy sampled channel data (signal)
%             dat.ts   :   time stamps for each csc sample
%             dat.fs   :   sampling frequency
%             (optional)
%             dat.info :   meta info on data
%
%          2) structure opt with fields:
%             opt.ts   :  pair of timestamps for limiting data load to time range 
%                        eg opt.ts=[1.36e6 2.34e6];
%
%           opt.ftype:  string with fiel type indicator
%                        eg 'ncs'
%
% (c) Ullrich Bartsch, University of Bristol 2014
% ubartsch(at)gmail.com
%% --------------------------------------------------------------------------



% check opt fields: antype, refs

% prepare data
warning off all 
msg0=['Loading ' opt.pat opt.fn  '_' opt.detect '.mat'] ;
mh = waitbar(0,msg0,'name', 'Slow detection 0.2 beta');

% load saved rectified data?
if opt.load && exist([opt.pat opt.fn  '_' opt.detect  '.mat'],'file') ==2
    load ([opt.pat opt.fn '_' opt.detect '.mat'],'dat');
    waitbar(1,mh,'Done');
else
    %% downsampling and overwriting orig data to save memory 
    waitbar(1/5,mh,msg0); drawnow;
    [dat.csc,dat.ts,dat.fs]=sw_dsample_eeg(dat.csc,dat.ts,dat.fs,opt.reFs); 
    waitbar(2/5,mh,msg0); drawnow;
    
    %% zscore?
    [dat.z, dat.cscstd]=zscore(dat.csc); 

    %% rectify
    [dat]=sw_rectify_csc(dat,opt.filterband,0,[]);
    waitbar(3/5,mh,msg0) ;drawnow;
    
    %% get envelope %%not for slow waves
    % hilbert transform
    % hh=abs(hilbert(cscx.z));
    
    %spline fit to peaks
    %[mx,ind] = findpeaks(dat.rz); 
    % dat.env=spline(dat.ts(ind),mx,dat.ts); % spline envelope
   
%     if opt.smoothenv(1)
%         dat.env=moving_average(dat.env,opt.smoothenv(2)*cFs);
%     end
    
    waitbar(4/5,mh,msg0); drawnow;
%%    
    if opt.save
        save ([opt.pat opt.fn '_' opt.detect '.mat'], 'dat', 'opt' );
        waitbar(1,mh,['Saved filtered data to ' opt.pat opt.fn '_' opt.detect '.mat']);
        drawnow;
    end
    
    
end
close(mh)







end


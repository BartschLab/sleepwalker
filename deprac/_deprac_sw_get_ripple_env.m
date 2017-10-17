function [dat,opt ]= sw_get_env(dat,opt)
% [env ]= detect_get_env(dat,opt)
%--------------------------------------------------------------------------
% function calculate the envelope (~power) from a filtered signal
% 
% inputs:  1) structure with fields
%             dat.csc  :   continuoulsy sampled channel data (signal)
%             dat.ts   :   time stamps for each csc sample
%             dat.fs   :   sampling frequency
%             (optional)
%             dat.info :   meta info on data

%          2) structure opt with fields:


%             opt.ts   :  pair of timestamps for limiting data load to time range 
%                        eg opt.ts=[1.36e6 2.34e6];
%
%           opt.ftype:  string with fiel type indicator
%                        eg 'ncs'

% check opt fields: antype, refs

% prepare data
warning off all 
fn0= [opt.pat opt.fn  '_' opt.detect '.mat']; 
msg0=['Calculating the envelope...'] ;
mh = waitbar(0,msg0,'name', 'Ripple detection 0.2 beta');

% load saved rectified data?
if opt.load && exist(fn0,'file') ==2
    
    msg0=['Loading ' fn0] ;
    waitbar(0.5,mh,msg0,'name', 'Ripple detection 0.2 beta');
    load (fn0,'dat');
    waitbar(1,mh,'Done');
else
    %% downsampling and overwriting orig data to save memory 
    waitbar(1/5,mh,msg0); drawnow;
    
    [dat.csc,dat.ts,dat.fs]=sw_dsample_lfp(dat.csc,dat.ts,dat.fs,opt.reFs); 
    waitbar(2/5,mh,msg0); drawnow;
    
    %% zscore signal as well (for displaying only)
    [dat.z, dat.cscstd]=zscore(dat.csc); 

    %% rectify
    [dat]=sw_rectify_csc(dat,opt.filterband,0,[]);
    waitbar(3/5,mh,msg0) ;drawnow;
    
    %% get envelope 
    % hilbert ransform
    % hh=abs(hilbert(cscx.z));
    
    %spline fit peaks of zscored rectified signal: dat.rz
    [mx,ind] = findpeaks(dat.rz); 
    dat.env=spline(dat.ts(ind),mx,dat.ts); % spline envelope
   
    if opt.smoothenv(1)
        dat.env=moving_average(dat.env,opt.smoothenv(2)*cFs);
    end
    
    waitbar(4/5,mh,msg0); drawnow;
    
    if opt.save
        save (fn0, 'dat', 'opt' );
        waitbar(1,mh,['Saved filtered data to ' fn0 ]);
        drawnow;
    end
    
    
end
close(mh)







end


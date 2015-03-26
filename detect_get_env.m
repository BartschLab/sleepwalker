function [env ]= detect_get_env(dat,opt)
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

%          2) structure opt with fields:


%             opt.ts   :  pair of timestamps for limiting data load to time range 
%                        eg opt.ts=[1.36e6 2.34e6];
%
%           opt.ftype:  string with fiel type indicator
%                        eg 'ncs'



% check opt fields: antype, refs

% prepare data
warning off all
% load saved rectified data?
if opt.load && exist([opt.pat opt.fn  '_' opt.analysistype  '.mat'],'file') ==2
   
    msg0=['Loading ' pat fn  '_' opt.analysistype '.mat'] ;
    mh = waitbar(0,msg0,'name', 'Ripple detection 0.2 beta');
    load ([pat fn '_' opt.analysistype '.mat']);
    waitbar(1,mh,'Done');
    
else
        
    waitbar(1/5,mh,msg0); drawnow;
    [env.cscr,env.tsr,env.fsr]=dsample_eeg(dat.csc0,dat.ts,dat.fs,opt.reFs); 
    waitbar(2/5,mh,msg0); drawnow;
    
    %[dat.cscz, dat.cscstd]=zscore(dat.cscr); 

    %rectify
    [env2]=rectify_csc(env.cscr,env.fsr,opt.filterband,1);
    waitbar(3/5,mh,msg0) ;drawnow;
    
    %get envelope 
    % hilbert ransform
    % hh=abs(hilbert(cscx.z));
    
    %spline fit to peaks
   [mx,ind] = findpeaks(env2.rz); 
    env=spline(cts(ind),mx,dat.tsr); % spline envelope
   
    if opt.smoothenv(1)
        env=moving_average(env,opt.smoothenv(2)*cFs);
    end
    
    waitbar(4/5,mh,msg0); drawnow;
    
    if opt.save
        save ([pat fn '_ripple.mat'], 'env' );
        waitbar(1,mh,['Saved filtered data to ' pat fn '_ripple.mat']);
        drawnow;
    end
    
    
end
%close(mh)







end


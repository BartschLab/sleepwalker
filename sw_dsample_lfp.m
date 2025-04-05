function [dat_rs]=sw_dsample_lfp(dat,reFs)
% resample_eeg changes the the sampling rate of a csc trace and generates 
% new timestamps
% Example [re_csc,re_cts,reFs2]=sw_dsample_lfp(dat,reFs)
% inputs: csc = csc samples vector as loaded with load_eeg
%         cts = originals timestamps vector
%         cFs = original sampling frequency
%         reFs = desired sampling frequency 
%outputs:
%         re_csc = new csc samples vector as loaded with load_eeg
%         re_cts = new timestamps vector
%         reFs2 =  new sampling frequency 

dat_rs = dat;
fs= dat.fs;
n=floor(fs/reFs);

if isfield (dat, 'scoring')
    sc=dat.scoring.cont;
end

m=0;

if reFs>=fs
    disp('  resample_eeg> reFs>=cFs, input unchanged!')
    return
else
    
    if all(size(dat.csc)>1) && size(dat.csc,1)<size(dat.csc,2)
        % it's a matrix! transpose samples to columns before ds
        m=1;
    end
   


    %disp(['  resample_eeg> downsampling by factor' num2str(n) ])
    reFs2=floor(fs/n);
    re_cts=downsample([dat.ts]',n);
    re_csc=downsample([dat.csc]',n);


    
    dat_rs.csc=re_csc';
    dat_rs.ts=re_cts';
   
    dat_rs.fs=reFs2;

    
    if isfield(dat,'scoring')
        re_scc=downsample(dat.scoring.cont,n); 
        dat_rs.scoring.cont=re_scc;
    end

     if isfield(dat,'noise') && isfield (dat.noise,'noisex0')
        re_noi=downsample(dat.noise.noisex0,n); 
        dat_rs.noise.noisex0=re_noi;
    end


    end
    
end  



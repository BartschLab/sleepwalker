function dat= sw_filter_lfp (dat, opt)
% function to filter lfp before downsampling 
% check for previously filtered data


if isfield (dat,'info')  % widepass
    
    if exist([ opt.pat  dat.info.fn(1:end-4) '_' opt.detect  '_widepass.mat'],'file')==2 && opt.load==1
        
            
        load([ opt.pat dat.info.fn(1:end-4) '_' opt.detect  '_widepass.mat']);
        disp (  '    sw >  loaded previously saved filtered dataset! Set opt.load=0 to disable!')

    else
        disp ([ '    sw > wide bandpass filtering...: '])
        dat.csc= eegfilt(dat.csc,dat.fs,0.5,0);

        switch  opt.detect
            case 'delta'       
                   dat.csc= eegfilt(dat.csc,dat.fs,0,10);
            case 'spindle'        
                   dat.csc= eegfilt(dat.csc,dat.fs,0,35);          
            case 'ripple'
                   dat.csc= eegfilt(dat.csc,dat.fs,0,400);
        end

        if opt.save  % save filtered data to mat file for faster re-loading
            % 
            disp ([ '   sw > saving wide bandpass filtered data to: '])
            disp (opt.pat)
            disp ([ dat.info.fn(1:end-4) '_' opt.detect  '_widepass.mat'])
            
            save([ opt.pat dat.info.fn(1:end-4) '_' opt.detect  '_widepass.mat'],'dat')
        end
    end


% else % bandpass
%      dat.csc= eegfilt(dat.csc,dat.fs,0.5,0);
% 
%     switch  opt.detect
%         case 'delta'       
%                dat.csc= eegfilt(dat.csc,dat.fs,0,10);
%         case 'spindle'        
%                dat.csc= eegfilt(dat.csc,dat.fs,0,35);          
%         case 'ripple'
%                dat.csc= eegfilt(dat.csc,dat.fs,0,400);
%     end
end
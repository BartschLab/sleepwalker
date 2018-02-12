function dat= sw_filter_lfp (dat, opt)
% function to filter lfp before downsampling 
% check for previously filtered data
if isfield (dat,'info')
    
    if exist([ dat.info.fn(1:end-4) '_filt_' opt.detect '.mat'],'file')==2 && opt.load==1

        load([ dat.info.fn(1:end-4) '_filt_' opt.detect '.mat']);

    else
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
            disp([ '  > saving broadband filtered data to: ' dat.info.fn(1:end-4) '_filt_' opt.detect '.mat'])
            save([ dat.info.fn(1:end-4) '_filt_' opt.detect '.mat'],'dat')
        end
    end


else
     dat.csc= eegfilt(dat.csc,dat.fs,0.5,0);

    switch  opt.detect
        case 'delta'       
               dat.csc= eegfilt(dat.csc,dat.fs,0,10);
        case 'spindle'        
               dat.csc= eegfilt(dat.csc,dat.fs,0,35);          
        case 'ripple'
               dat.csc= eegfilt(dat.csc,dat.fs,0,400);
    end
end
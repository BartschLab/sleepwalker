function [da] = detect_load_data (dat, datatype, ftype)
% function to load LFP/EEG data 



if  isstr(dat)
    % string input : load from file
    
elseif isarray(dat)
    % direct data input
    
end
    


switch datatype
    case 'LFP'
 
      
        switch ftype
            case 'mat'
                data=load ([pat fn ext]);
                name= fieldnames(data);
                data=getfield(data,name{1});
                csc0=data.values*data.scale*1e6;
                cts=data.times;
                cFs=1/data.interval;
            case 'abf'    
                [d,si]=abfload([pt fn ext]);

                cFs=round(1/si*1e6);
                cts=0:si:(length(d)*si)-1;
            case 'abf2'
                [csc,cts,cFs] = axon_get_cont_data([pat fn ext]);

            case 'ncs'
                if isfield(opt,'ts')
                   [csc0,cts,cFs,props] = load_csc([pat fn ext],'ts',opt.ts);
                else
                   [csc0,cts,cFs,props] = load_csc([pat fn ext],'all');
                end

        end

    
    
  case 'EEG'
     
     
     
     
end



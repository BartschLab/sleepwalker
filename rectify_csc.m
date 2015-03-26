function [cscx]=rectify_csc(csc,cFs,band,av, sd)
% rectify single csc
% uses eeglab eegfilt function!
% inputs: csc = single csc channel as vector
%          cFs = samplig rate in Hz, eg >> cFs=1024;
%          band = filter band values in Hz, eg >> band=[8 15];  
%          av = flag to calc moving average with x sec windows
%          eg >> av=[1 0.5]; mov_av with .5 sec win
% outputs: csx.f = filtered trace
%          csx.fz = z-score of filtered trace
%          csx.r = rectified trace
%          csx.rz = z-score of rectified trace

%U Bartsch, Univ of Bristol 2010

if size(csc,1)>size(csc,2) 
    csc=csc';
end

cscx.f= eegfilt(csc,cFs,band(1),band(2)); %filter
[cscx.fz,cscx.fzmean, cscx.fzstd] =zscore(cscx.f');

% rectify for event detection:     

if isempty(sd)
   cscx.r= sqrt((cscx.f).^2 ); 
   [cscx.rz, cscx.rzmean, cscx.rzstd]=zscore(cscx.r);

else
   % if signal is part of a longer acquisition, oen migth want to noramlise
   % by the whole signal SD   
   
   [cscx.rz, cscx.rzmean, cscx.rzstd] =zscore_externalSD(cscx.r,0,sd,1);
end



if av(1)
    cscx.rav=moving_average(cscx.rz,av(2)*cFs/2);
end


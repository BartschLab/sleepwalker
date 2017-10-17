function [noise]=sw_simple_noise_rejection(varargin)
% %sleepwalker help---------------------------------------------------------
%  [noise]=sw_simple_noise_rejection(dat, nthreshold, view)
%  sleepwalker simple noise rejection
%  inputs: 
%
%  outputs:
%
%  (c) Ullrich Bartsch, University of Bristol 2014
%  ubartsch(at)gmail.com
% %------------------------------------------------------------------------
win=0.1;
 fprintf('\n   sleepwalker noise rejection \n')

if nargin<1
   eval  ( [ 'help sw_simple_noise_rejection' ]) 
   error ( '\n   sleepwalker error  \n   Check the .m-file header for help!' )
   
elseif nargin==1
    dat=varargin{1};% data structure 
    nthreshold=25;  % noise theshold in SD of broadband signal
    view=0;         % no manual review
    fprintf('    > using standard values: threshold = %d,  no manual review. \n', nthreshold) 
elseif nargin==2
    dat=varargin{1}; % data structure
    nthreshold=varargin{2}; % threshold provided
    fprintf('    > using custom value: threshold = %d,  no manual review. \n', nthreshold) 
    view=0;         % no manual review
elseif nargin==3
    dat=varargin{1}; % data structure
    nthreshold=varargin{2}; % threshold provided
    view=varargin{3}; 
    fprintf('    > using custom value: threshold= %d,  manual review=  %d \n', nthreshold, view) 
   
else
    eval  ( [ 'help run_ripple_LFP' ])
    error ( '   sleepwalker error: too many arguments for run_ripple_LFP! \n   Check the .m-file header for help!')
     
end

%% zscore the broadband signal and create logical mask to exclude high SD data points
zcsc=zscore(dat.csc);
noise0=(zcsc>nthreshold);
nstarti = find(zcsc(1:end-1)<nthreshold & zcsc(2:end)>nthreshold );
nstopi = find(zcsc(1:end-1)>nthreshold & zcsc(2:end)<nthreshold  );

if any(noise0)

    %% review noise manually

    if view
        % manual review of detected noise
        

        figure(1)
        plot(dat.ts,dat.csc,'k')
        hold on
        plot(dat.ts(noise0),dat.csc(noise0),'b.')
        plot(dat.ts(nstarti),dat.csc(nstarti),'go')
        plot(dat.ts(nstopi),dat.csc(nstopi),'ro')
        hold off
        formatfig
        title('Press any key to view detected noise epochs!')
        for j=1:length(nstarti)

            set(gca,'xlim', [dat.ts(nstopi(j))-win dat.ts(nstopi(j))+win])
            resp{j} = input ( '    > include selection as noise [y/n] > ','s');

        end    
        %% remove unwanted noise epochs
        k=strcmpi(resp,'n');
        nstarti(k)=[];nstopi(k)=[];
        close(figure(1));
end   
    
if ~isempty(nstarti)    
        %% generate final noise struct
        for j=1:length(nstarti)
            noise(j).ind=nstarti(j):nstopi(j);
            noise(j).startind=nstarti(j);
            noise(j).stoptind=nstopi(j);
            noise(j).ts_start=dat.ts(nstarti(j));
            noise(j).ts_stop=dat.ts(nstopi(j));   
        end


        fprintf('    > %d noise episodes included \n',  length(noise) )
        figure(1)
        plot(dat.ts,dat.csc,'k')
        hold on
        plot(dat.ts(noise0),dat.csc(noise0),'b.')
        plot(dat.ts(nstarti),dat.csc(nstarti),'go')
        plot(dat.ts(nstopi),dat.csc(nstopi),'ro')
        hold off
        formatfig
        
        for j=1:length(nstarti)
            title([ ' noise epoch #' num2str(j)] )
            set(gca,'xlim', [dat.ts(nstopi(j))-win dat.ts(nstopi(j))+win])
            %resp{j} = input ( '    > include selection as noise [y/n] > ','s');
            pause(1)

        end    
        close(figure(1));
    else
        
        fprintf('    > %d noise episodes included \n',  0 )
        
        noise=[];
    end
    
    
else
    
    
    fprintf('    > no noise detected at current threshold = %d \n', nthreshold )
    noise=[];
end

%%
% for i=1:length(k)
%     plot(





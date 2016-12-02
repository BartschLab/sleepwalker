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
% changelog
% fixed windows around putative noise events 12/10/16, UB

% %------------------------------------------------------------------------

 fprintf('\n   sleepwalker noise rejection \n')

if nargin<1
   eval  ( [ 'help sw_simple_noise_rejection' ]) 
   error ( '\n   sleepwalker error  \n   Check the .m-file header for help!' )
   
elseif nargin==1
    dat=varargin{1};% data structure 
    nthreshold=25;  % noise theshold in SD of broadband signal
    view=0;         % no manual review
    fprintf('    > using standard values: threshold = %g,  no manual review. \n', nthreshold) 
elseif nargin==2
    dat=varargin{1}; % data structure
    nthreshold=varargin{2}; % threshold provided
    fprintf('    > using custom value: threshold = %g,  no manual review. \n', nthreshold) 
    view=0;         % no manual review
elseif nargin==3
    dat=varargin{1}; % data structure
    nthreshold=varargin{2}; % threshold provided
    view=varargin{3}; 
    fprintf('    > using custom value: threshold= %g,  manual review=  %d \n', nthreshold, view) 
   
else
    eval  ( [ 'help run_ripple_LFP' ])
    error ( '   sleepwalker error: too many arguments for run_ripple_LFP! \n   Check the .m-file header for help!')
     
end

%% zscore the broadband signal and create logical mask to exclude high SD data points
win=0.25;

zcsc=zscore((dat.csc).^2);
noise0=(zcsc>nthreshold);
nstarti = find (zcsc(1:end-1)<nthreshold & zcsc(2:end)>nthreshold );
nstopi = find  (zcsc(1:end-1)>nthreshold & zcsc(2:end)<nthreshold );



for i=1:length(nstarti)
    tmp1 = nstarti(i) -round(win*dat.fs);
    if tmp1<1; tmp1=1; end;
    nstarti(i)=tmp1;
    
    tmp2=nstopi(i);
    tmp2=tmp2+round(dat.fs*win);
    if tmp2>length(dat.csc);
        tmp2=length(dat.csc);
    end;
     nstopi(i)=tmp2;
end

plot(dat.ts,zcsc,'k')
plot(dat.ts,dat.csc)
%get moving window of SD


% nwin=length(dat.ts)/(dat.fs*win);
% 
% for i=1:length(win)
% end
    

if any(noise0)

    %% review noise manually

    if view
        % manual review of detected noise
        

        figure(2)
        clf;
        set(gcf,'position',[ 1162         638         523         283])
        plot(dat.ts,zcsc,'k')
        
        hold on
        plot(dat.ts(noise0),zcsc(noise0),'b.')
        plot(dat.ts(nstarti),zcsc(nstarti),'go')
        plot(dat.ts(nstopi),zcsc(nstopi),'ro')
        hold off
        formatfig
        title('Press any key to view detected noise epochs!')
        for j=1:length(nstarti)

            set(gca,'xlim', [dat.ts(nstarti(j))-win*2 dat.ts(nstopi(j))+win*2])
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
        figure(2)
        plot(dat.ts,dat.csc,'k')
        hold on
        plot(dat.ts(noise0),dat.csc(noise0),'b.')
        plot(dat.ts(nstarti),dat.csc(nstarti),'go')
        plot(dat.ts(nstopi),dat.csc(nstopi),'ro')
        hold off
        formatfig
        
%         for j=1:length(nstarti)
%             title([ ' noise epoch #' num2str(j)] )
%             set(gca,'xlim', [dat.ts(nstopi(j))-win dat.ts(nstopi(j))+win])
%             %resp{j} = input ( '    > include selection as noise [y/n] > ','s');
%             pause(0.2)
% 
%         end    
%         close(figure(1));
    else
        
        fprintf('    > %d noise episodes excluded \n',  0 )
        
        noise=[];
 end
    
    
else
    
    
    fprintf('    > no noise detected at current threshold = %d \n', nthreshold )
    noise=[];
end

%%
% for i=1:length(k)
%     plot(





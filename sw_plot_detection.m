
function [fh]= sw_plot_detection(dat,ev, stats,opt)

%plot the results

if opt.plt
    fh=figure(1);
    clf;
    set(fh,'name', [opt.detect  ' detection , summary of results'],'color','w','PaperPositionMode','auto', 'position',[100 100 600 800])
    subplot(5,2, 1:2)
    plot([0 1],[0 1],'w.');
    set(gca, 'box', 'off', 'xcolor', 'w' , 'ycolor' ,'w','xlim',[0 1])%,...
      %'xtick',[],'ytick',[],'outerposition',proppos);
    xpos=0.01; xpos2=0.5; xpos3=0.8;
    %xpos2=0.5;
    fontnm='FixedWidth';
    text(xpos,1.3,  opt.detect , 'fontsize',14,'FontName',fontnm)
    text(xpos,1, [ dat.info.fn ], 'fontsize',8,'FontName',fontnm)
    text(xpos,0.8, ['Detected: ' num2str(size(ev,2)) ' ' opt.detect ' events in ' num2str(length(dat.ts)/dat.fs/60)...
                     ' mins  = ' num2str(size(ev,2)/(length(dat.ts)/dat.fs)) ' Hz ' ], 'fontsize',10,'FontName',fontnm )
    
    text(xpos,0.6, ['mean length: ' num2str(stats.mlen*1000), ' ms' ], 'fontsize',10,'FontName',fontnm)
    text(xpos2,0.6, ['mean amp: ' num2str(stats.mamp), ' uV' ], 'fontsize',10,'FontName',fontnm)
    text(xpos,0.4, ['mean freq: ' num2str(stats.mfreq), ' Hz' ], 'fontsize',10,'FontName',fontnm)
    %text(xpos,0.8, ['      ' fstr.day ' at ' fstr.time ], 'fontsize',14,'FontName',fntstr)

    h1=subplot(5,2,3:4);
    plot((dat.ts-dat.ts(1))/60,dat.csc,'k');
    hold on
    if isfield (ev,'tsabsmax')
         kk= ismember(dat.ts,[ev.tsabsmax]);
         plot( ([ev.tsabsmax]-dat.ts(1))/60 , dat.csc(kk) ,'.r');
    else
         kk= ismember(dat.ts,[ev.tspeak]);
         plot( ([ev.tspeak]-dat.ts(1))/60 , dat.csc(kk) ,'.r');
    end

  
    
    
  
    %line(([[ev.tsabsmax]' [ev.tsabsmax]']'-dat.ts(1))./60, repmat([0 1000],length([ev.tsabsmax]),1)' ,'color','r');
    hold off
    axis tight
    ylabel('uV')
    box off
    set(h1,'xticklabel',[],'TickDir','out', 'xcolor','w')
    
        
    h2=subplot(5,2,5:6); %% event properties over time
    % moving average plot?
    plot((stats.tsbin-dat.ts(1))/60,zscore(stats.avc),'k'); 
    hold on
    plot((stats.tsbin-dat.ts(1))/60,zscore(stats.avamp),'b');
    plot((stats.tsbin-dat.ts(1))/60,zscore(stats.avlen),'r');
    plot((stats.tsbin-dat.ts(1))/60,zscore(stats.avfreq),'g');
    hold off
    axis tight
    box off
    
%     % moving average plot?
%     if isfield (ev,'tsabsmax')
%           plot([ev.tsabsmax]/60, [ev.amplitude] ,'.-k'); 
%     else
%           plot([ev.tspeak]/60, [ev.amplitude] ,'.-k');
%     end
%    
%     hold on
%     
%     plot((stats.tsbin-dat.ts(1))/60,zscore(stats.avamp),'b');
%     plot((stats.tsbin-dat.ts(1))/60,zscore(stats.avlen),'r');
%     plot((stats.tsbin-dat.ts(1))/60,zscore(stats.avfreq),'g');
%     hold off
%     axis tight
%     box off
    
    legend({'# events', 'Amplitude','Lengths','Frequency'},'FontSize',7,...
            'position',[  0.759  0.761        0.171     0.079])  
    xlabel('Time(min)')
    ylabel('z-score')
    set(h2,'TickDir','out');
    set(h2, 'position',[0.13    0.49  0.775  0.124]);
    
    linkaxes([h1 h2],'x')
    subplot(5,2,7)
    plot(stats.sta_t,stats.sta_s,'r')
    title('Wave triggered average')
    switch opt.detect
        case 'ripple'
            axis([-0.05 0.05 -500 500]);
        case 'spindle'
            axis([-0.5 0.5 -500 500]);
        case 'delta'
            ly=min(stats.sta_s)+(min(stats.sta_s)/100*20);
            hy=max(stats.sta_s)+(max(stats.sta_s)/100*20);
            axis([-0.5 0.5  ly hy]);
    end
    box off
    
     
     subplot(5,2,8)
     line([ stats.mfreq stats.mfreq],[ 0 max(stats.freq)+5],'color',[1 0 0] ,'linewidth',2)
     hold on 
     bar(stats.freqbin,stats.freq,'k', 'barwidth',1)
     hold off
     axis([ opt.freqbin(1) opt.freqbin(end) 0 max(stats.freq)+5])
     title ('Frequency distribution')
     xlabel('Hz')

    
     subplot(5,2,9)
     line([ stats.mamp stats.mamp],[ 0 max(stats.amp)+5],'color',[1 0 0] ,'linewidth',2)
     hold on 
     bar(stats.ampbin,stats.amp,'k', 'barwidth',1)
     hold off
     axis([ opt.ampbin(1) opt.ampbin(end) 0 max(stats.amp)+5])
     title ('Amplitude distribution')
     xlabel('uV')


     subplot(5,2,10)
     line([ stats.mlen stats.mlen],[ 0 max(stats.len)+5],'color',[1 0 0] ,'linewidth',2)
     hold on 
     bar(stats.lenbin,stats.len,'k','barwidth',1)
     hold off
     axis([  opt.lenbin(1) opt.lenbin(end) 0 max(stats.len)+5])
     title ('Length distribution')
     
     
     print ('-dpdf','-painters' ,[opt.pat opt.fn '_' opt.detect '.pdf'])
     disp(['  > created '  opt.pat opt.fn '_' opt.detect '.pdf'])
else
    fh=[];
    
end
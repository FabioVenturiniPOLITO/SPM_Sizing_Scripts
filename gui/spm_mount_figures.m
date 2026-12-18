function spm_mount_figures(figures,group,replace)
% Move complete original plots into tabs, including associated legends.
if replace, delete(group.Children); end
for k=1:numel(figures)
    fig=figures(k); name=get(fig,'Name');
    if isempty(name)
        axes=findall(fig,'Type','axes');
        if ~isempty(axes), name=get(get(axes(1),'Title'),'String'); end
        if isempty(name), name=sprintf('Plot %d',k); end
    end
    tab=uitab(group,'Title',name);
    children=allchild(fig);
    % Axes must move before their legends (MATLAB requires a shared parent).
    isAxes=arrayfun(@(h) strcmp(get(h,'Type'),'axes'),children);
    children=[children(isAxes); children(~isAxes)];
    for child=children(:)'
        if ~any(strcmp(get(child,'Type'),{'axes','legend','colorbar','uitable','uicontrol','uipanel','uitabgroup'}))
            continue;
        end
        if isprop(child,'Units'), set(child,'Units','normalized'); end
        if ~isequal(get(child,'Parent'),tab), set(child,'Parent',tab); end
    end
    delete(fig);
end
end

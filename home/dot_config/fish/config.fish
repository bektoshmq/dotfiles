if status is-interactive
    # Commands to run in interactive sessions can go here
end

if type -q starship
    starship init fish | source
end
if type -q zoxide
    zoxide init fish | source
end
if type -q atuin
    atuin init fish --disable-up-arrow | source
end

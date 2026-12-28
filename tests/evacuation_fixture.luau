-- Presentation examples only. Do not send these fields to a remote.
return function(revision, phase)
    local chest={}
    local names={"Dây đồng","Mạch nguồn","Chip giải mã","Mắt bão","Hạt sao băng","Mẫu đỏ"}
    local icons={1,5,5,10,10}
    local values={200,800,3200,12800,51200}
    for i,name in names do
        chest[i]={id="c"..i,x=(i-1)%3+1,y=math.ceil(i/3),w=1,h=1,
            revealed=true,name=name,grade=i,value=values[i],icon=icons[i],use="Trao đổi"}
    end
    return {
        version="ptpt-preview/2",revision=revision,spawn="D",raidId="demo-1",phase=phase or "raid",
        startsAt=1000,endsAt=1360,objective="Thu hồi vật phẩm",
        squad={"An","Minh","Lam","Tú"},hp=86,stamina=72,capacity="0 / 6",
        chest={id="crate",items=chest,cols=3,rows=2},bag={items={},cols=3,rows=2},
        allowed={deploy=true,loadout=true,inspect=true,take=true,takeAll=true,sort=true,move=true},
        events={},markers={},status="ready",
    }
end

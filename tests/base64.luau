local lut={}
local chars="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
for i=1,#chars do lut[chars:byte(i)]=i-1 end
local function decode(_,buf)
    local str=buffer.tostring(buf)
    local out=buffer.create(#str/4*3-#str:match("=*$"))
    local n,bits,k=0,0,0
    for i=1,#str do
        local value=lut[str:byte(i)]
        if not value then break end
        n=n*64+value
        bits+=6
        if bits>=8 then
            bits-=8
            buffer.writeu8(out,k,bit32.rshift(n,bits))
            n=bit32.band(n,2^bits-1)
            k+=1
        end
    end
    return out
end
return decode

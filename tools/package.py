"""Separate the two authorities conflated by the 4.5.1 binary exporter."""
import zipfile
import struct
with zipfile.ZipFile("dist/base.apk") as src, zipfile.ZipFile("dist/package.apk","w") as dst:
    for entry in src.infolist():
        data = src.read(entry)
        if entry.filename == "AndroidManifest.xml":
            old = "com.levymtmr.valeambar.fileprovider".encode("utf-16le")
            new = "com.levymtmr.valeambar.initprovider".encode("utf-16le")
            assert data.count(old)==2 and len(old)==len(new)
            data = bytearray(data.replace(old,new,1))
            # The binary template writes the Vulkan required flag as a string.
            pos = 8
            while pos < len(data):
                tag, header, length = struct.unpack_from("<HHI",data,pos)
                assert length>0
                if tag==0x102:
                    offset, size, count = struct.unpack_from("<HHH",data,pos+header+8)
                    for i in range(count):
                        p = pos+header+offset+i*size
                        name,raw = struct.unpack_from("<II",data,p+4)
                        idx = struct.unpack_from("<I",data,36+name*4)[0]
                        start = 8+struct.unpack_from("<I",data,28)[0]+idx+2
                        if data[start:start+16]=="required".encode("utf-16le") and data[p+15]==3:
                            value = 8+struct.unpack_from("<I",data,28)[0]+struct.unpack_from("<I",data,36+raw*4)[0]+2
                            flag = data[value:value+8]=="true".encode("utf-16le")
                            struct.pack_into("<IHBBI",data,p+8,0xffffffff,8,0,18,0xffffffff if flag else 0)
                        if data[start+14:start+16]==bytes(2) and data[start:start+14]=="version".encode("utf-16le") and data[p+15]==3:
                            value = 8+struct.unpack_from("<I",data,28)[0]+struct.unpack_from("<I",data,36+raw*4)[0]
                            n = struct.unpack_from("<H",data,value)[0]
                            number = int(data[value+2:value+2+2*n].decode("utf-16le"),0)
                            struct.pack_into("<IHBBI",data,p+8,0xffffffff,8,0,16,number)
                pos+=length
        dst.writestr(entry,data)
    dst.write("dist/dex/classes.dex","classes2.dex")

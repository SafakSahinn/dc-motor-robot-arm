function esp32_close(sp)
% ESP32_CLOSE  .NET seri portu kapatır (hata vermez).
try
    if sp.IsOpen, sp.Close(); end
    sp.Dispose();
catch
end
end

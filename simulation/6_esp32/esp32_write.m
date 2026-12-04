function esp32_write(sp, p)
% ESP32_WRITE  uint8 vektörü seri porta yazar.
p = uint8(p(:).');
sp.Write(p, 0, numel(p));
end

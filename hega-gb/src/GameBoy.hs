-- A 32 KiB monochrome cartridge, no bank controller.
module GameBoy (cartridge, lcdc, ly, bgp, tileData, tileMap) where

import qualified Data.ByteString as B
import Data.Char (ord)
import Data.Word (Word8, Word16)
import SM83 (Line, assemble, jp, nop)

-- Offsets from $FF00 for LDH.
lcdc, ly, bgp :: Word8
lcdc = 0x40
ly   = 0x44
bgp  = 0x47

tileData, tileMap :: Word16
tileData = 0x8000
tileMap  = 0x9800

cartridge :: String -> String -> [Line] -> [Line] -> Either String B.ByteString
cartridge title entry code tiles = do
    if length title > 15 || any (\c -> c < ' ' || c > '_') title
        then Left "Use at most 15 uppercase ASCII characters for the title"
        else Right ()
    blocks <- assemble [(0x0100, [nop, jp entry]), (0x0150, code), (0x4000, tiles)]
    -- $0134..$014C contain the title and cartridge settings, zero for ROM-only.
    let fields = map (fromIntegral . ord) title ++ replicate (25 - length title) 0
        check = foldl (\acc byte -> acc - byte - 1) 0 fields
        header = logo ++ fields ++ [check, 0, 0]
    case blocks of
        [(_, boot), (_, body), (_, graphics)] -> do
            bank0 <- pad 0x4000 (replicate 0x100 0 ++ boot ++ header ++ body)
            bank1 <- pad 0x4000 graphics
            let rom = bank0 ++ bank1
                total = sum (map fromIntegral rom) :: Word16
                checksum = [fromIntegral (total `div` 256), fromIntegral total]
            pure (B.pack (take 0x14E rom ++ checksum ++ drop 0x150 rom))
        _ -> Left "Expected entry, code and tile sections"
  where
    pad n xs
        | length xs > n = Left "Section exceeds its ROM bank"
        | otherwise = Right (xs ++ replicate (n - length xs) 0)

-- Fixed boot bytes from the original HEGA cartridge module.
logo :: [Word8]
logo =
    [ 0xCE, 0xED, 0x66, 0x66, 0xCC, 0x0D, 0x00, 0x0B, 0x03, 0x73, 0x00, 0x83, 0x00, 0x0C, 0x00, 0x0D
    , 0x00, 0x08, 0x11, 0x1F, 0x88, 0x89, 0x00, 0x0E, 0xDC, 0xCC, 0x6E, 0xE6, 0xDD, 0xDD, 0xD9, 0x99
    , 0xBB, 0xBB, 0x67, 0x63, 0x6E, 0x0E, 0xEC, 0xCC, 0xDD, 0xDC, 0x99, 0x9F, 0xBB, 0xB9, 0x33, 0x3E
    ]

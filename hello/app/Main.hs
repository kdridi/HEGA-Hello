module Main (main) where

import qualified Data.ByteString as B
import Data.Word (Word8)
import GameBoy
import SM83
import System.Environment (getArgs)
import System.Exit (die)

-- One tile, eight rows of two bitplanes. The border uses shade 1, the centre shade 2.
square :: [Word8]
square = [0xFF, 0x00] ++ concat (replicate 6 [0x81, 0x7E]) ++ [0xFF, 0x00]

start :: [Line]
start =
    [ label "Start"
    , di
    , ldSP 0xE000
    , label "WaitVBlank"
    , ldhRead ly
    , cpA 144
    , jrC "WaitVBlank"
    , xorA
    , ldhWrite lcdc           -- display off while writing video memory
    , addressHL "Square"
    , ldDE (tileData + 16)   -- slot 1, immediately after the blank tile
    , ldB (fromIntegral (length square))
    , label "Copy"
    , readHLInc
    , writeDE
    , incDE
    , decB
    , jrNZ "Copy"
    , call "Checkerboard"
    , ldA 0xE4               -- background palette
    , ldhWrite bgp
    , ldA 0x91               -- display on, background on, tiles at $8000
    , ldhWrite lcdc
    , label "Forever"
    , halt
    , jr "Forever"
    ]

-- Fill all 32 x 32 cells. The low bit of (row XOR column) alternates 0 and 1.
checkerboard :: [Line]
checkerboard =
    [ label "Checkerboard"
    , ldHL tileMap
    , ldD 32
    , label "Row"
    , ldE 32
    , label "Cell"
    , copyDToA
    , xorE
    , andA 1
    , writeHLInc
    , decE
    , jrNZ "Cell"
    , decD
    , jrNZ "Row"
    , ret
    ]

main :: IO ()
main = do
    args <- getArgs
    out <- case args of
        [] -> pure "hello.gb"
        [path] -> pure path
        _ -> die "Usage: hega-hello [OUT.gb]"
    let code = start ++ checkerboard
        tiles = [label "Square", db square]
    case cartridge "HEGA HELLO" "Start" code tiles of
        Left problem -> die problem
        Right rom -> B.writeFile out rom >> putStrLn (out ++ " (" ++ show (B.length rom) ++ " bytes)")

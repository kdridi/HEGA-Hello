-- Only the SM83 instructions used by the checkerboard.
module SM83
    ( Line, label, db, assemble
    , nop, di, halt, ret, jp, call, jr, jrC, jrNZ
    , ldA, ldB, ldD, ldE, ldSP, ldDE, ldHL, addressHL
    , ldhRead, ldhWrite, readHLInc, writeHLInc, writeDE, incDE
    , decB, decD, decE, copyDToA, xorA, xorE, andA, cpA
    ) where

import Control.Monad (foldM)
import Data.List (mapAccumL)
import Data.Word (Word8, Word16)

-- Most instructions already know their bytes. Branches need a second pass.
data Line = Label String | Bytes [Word8] | Absolute Word8 String | Relative Word8 String

label :: String -> Line
label = Label

db :: [Word8] -> Line
db = Bytes

nop, di, halt, ret, readHLInc, writeHLInc, writeDE, incDE :: Line
nop        = Bytes [0x00]
di         = Bytes [0xF3]
halt       = Bytes [0x76]
ret        = Bytes [0xC9]
readHLInc  = Bytes [0x2A]  -- LD A,[HL+]
writeHLInc = Bytes [0x22]  -- LD [HL+],A
writeDE    = Bytes [0x12]  -- LD [DE],A
incDE      = Bytes [0x13]

decB, decD, decE, copyDToA, xorA, xorE :: Line
decB     = Bytes [0x05]
decD     = Bytes [0x15]
decE     = Bytes [0x1D]
copyDToA = Bytes [0x7A]
xorA     = Bytes [0xAF]
xorE     = Bytes [0xAB]

ldA, ldB, ldD, ldE, ldhRead, ldhWrite, andA, cpA :: Word8 -> Line
ldA     n = Bytes [0x3E, n]
ldB     n = Bytes [0x06, n]
ldD     n = Bytes [0x16, n]
ldE     n = Bytes [0x1E, n]
ldhRead  n = Bytes [0xF0, n]  -- LDH A,[$FF00+n]
ldhWrite n = Bytes [0xE0, n]  -- LDH [$FF00+n],A
andA    n = Bytes [0xE6, n]
cpA     n = Bytes [0xFE, n]

littleEndian :: Word16 -> [Word8]
littleEndian n = [fromIntegral n, fromIntegral (n `div` 256)]

ldSP, ldDE, ldHL :: Word16 -> Line
ldSP n = Bytes (0x31 : littleEndian n)
ldDE n = Bytes (0x11 : littleEndian n)
ldHL n = Bytes (0x21 : littleEndian n)

jp, call, addressHL, jr, jrC, jrNZ :: String -> Line
jp        = Absolute 0xC3
call      = Absolute 0xCD
addressHL = Absolute 0x21
jr        = Relative 0x18
jrC       = Relative 0x38
jrNZ      = Relative 0x20

-- Pass 1 assigns addresses. Pass 2 resolves names, including forward references.
assemble :: [(Int, [Line])] -> Either String [(Int, [Word8])]
assemble sections = do
    names <- foldM define [] [(name, pc) | (_, block) <- located, (pc, Label name) <- block]
    let resolve name = maybe (Left ("Unknown label: " ++ name)) Right (lookup name names)
        emit (_, Label _) = Right []
        emit (_, Bytes xs) = Right xs
        emit (_, Absolute op name) = do
            target <- resolve name
            pure (op : littleEndian (fromIntegral target))
        emit (pc, Relative op name) = do
            target <- resolve name
            let distance = target - (pc + 2)
            if distance < -128 || distance > 127
                then Left ("Relative jump out of range: " ++ name)
                else Right [op, fromIntegral distance]
        encodeBlock (base, block) = do
            bytes <- mapM emit block
            pure (base, concat bytes)
    mapM encodeBlock located
  where
    located = [(base, snd (mapAccumL locate base block)) | (base, block) <- sections]
    locate pc line = (pc + size line, (pc, line))
    size (Label _)      = 0
    size (Bytes xs)     = length xs
    size (Absolute _ _) = 3
    size (Relative _ _) = 2
    define names (name, pc)
        | pc < 0 || pc > 0xFFFF = Left ("Address out of range: " ++ name)
        | name `elem` map fst names = Left ("Duplicate label: " ++ name)
        | otherwise = Right ((name, pc) : names)

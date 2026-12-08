module Test.Main where

import Prelude

import Effect (Effect)
import Effect.Ref as Ref
import Record (delete, equal, get, insert, merge, modify, rename, set)
import Record.Builder as Builder
import Record.Unsafe (unsafeHas)
import Test.Assert (assert')
import Type.Proxy (Proxy(..))

main :: Effect Unit
main = do
  let x = Proxy :: Proxy "x"
      y = Proxy :: Proxy "y"
      z = Proxy :: Proxy "z"

  assert' "insert, get" $
    get x (insert x 42 {}) == 42
  assert' "insert, modify, get" $
    get x (modify x (_ + 1) (insert x 42 {})) == 43
  assert' "set, get" $
    get x (set x 0 { x: 42 }) == 0
  assert' "set, modify, get" $
    get x (modify x (_ + 1) (set x 0 { x: 42 })) == 1
  assert' "delete, get" $
    get x (delete y { x: 42, y: 1337 }) == 42
  assert' "rename" $
    get y (rename x y { x: 42 }) == 42
  assert' "equal" $
    equal { a: 1, b: "b", c: true } { a: 1, b: "b", c: true }
  assert' "equal2" $
    not $ equal { a: 1, b: "b", c: true } { a: 1, b: "b", c: false }
  assert' "merge" $
    equal { x: 1, y: "y" } (merge { y: "y" } { x: 1, y: 2 })
  assert' "unsafeHas1" $
    unsafeHas "a" { a: 42 }
  assert' "unsafeHas2" $
    not $ unsafeHas "b" { a: 42 }

  let testBuilder = Builder.build (Builder.insert x 42
                                  >>> Builder.merge { y: true, z: "testing" }
                                  >>> Builder.delete y
                                  >>> Builder.modify x show
                                  >>> Builder.rename z y) {}

  assert' "Record.Builder" $
    testBuilder.x == "42" && testBuilder.y == "testing"

  assert' "Record.Builder.merge" $
    let { x, y, z } = Builder.build (Builder.merge { x: 1, y: "y" }) { y: 2, z: true }
          :: { x :: Int, y :: String, z :: Boolean }
    in x == 1 && y == "y" && z

  assert' "Record.Builder.union" $
    let { x, y, z } = Builder.build (Builder.union { x: 1, y: "y" }) { y: 2, z: true }
          :: { x :: Int, y :: String, y :: Int, z :: Boolean }
    in x == 1 && y == "y" && z

  assert' "Record.Builder.flip merge" $
    let { x, y, z } = Builder.build (Builder.flip Builder.merge { x: 1, y: "y" }) { y: 2, z: true }
          :: { x :: Int, y :: Int, z :: Boolean }
    in x == 1 && y == 2 && z

  assert' "Record.Builder.flip union" $
    let { x, y, z } = Builder.build (Builder.flip Builder.union { x: 1, y: "y" }) { y: 2, z: true }
          :: { x :: Int, y :: Int, y :: String, z :: Boolean }
    in x == 1 && y == 2 && z

  -- Keep the composed builder opaque to constant folding, as callers such as
  -- Yoga.JSON do when constructing a builder through typeclass dictionaries.
  chainRef <- Ref.new (Builder.insert x 41
    >>> Builder.insert y "kept"
    >>> Builder.modify x (_ + 1)
    >>> Builder.rename y z
    >>> Builder.delete x)
  chain <- Ref.read chainRef
  let built = Builder.buildFromScratch chain
  assert' "Record.Builder dynamic chain from scratch" $
    built.z == "kept" && not (unsafeHas "x" built) && not (unsafeHas "y" built)

  modifyRef <- Ref.new (Builder.modify x (_ + 1))
  modifyBuilder <- Ref.read modifyRef
  assert' "Record.Builder modify a fresh record" $
    (Builder.build modifyBuilder { x: 41 }).x == 42

  deleteRef <- Ref.new (Builder.delete x)
  deleteBuilder <- Ref.read deleteRef
  let deleted = Builder.build deleteBuilder { x: 41, y: 7 }
  assert' "Record.Builder delete from a fresh record" $
    deleted.y == 7 && not (unsafeHas "x" deleted)

  renameRef <- Ref.new (Builder.rename x z)
  renameBuilder <- Ref.read renameRef
  let renamed = Builder.build renameBuilder { x: 41, y: 7 }
  assert' "Record.Builder rename in a fresh record" $
    renamed.z == 41 && renamed.y == 7 && not (unsafeHas "x" renamed)

  sourceRef <- Ref.new { x: 21, y: "source" }
  source <- Ref.read sourceRef
  captureRef <- Ref.new (\_ -> source)
  capture <- Ref.read captureRef
  updateRef <- Ref.new (Builder.modify x (_ + (capture unit).x)
    >>> Builder.rename y z)
  update <- Ref.read updateRef
  let first = Builder.build update source
      second = Builder.build update source
  assert' "Record.Builder preserves captured source and can be reused" $
    first.x == 42 && first.z == "source" && second.x == 42 && second.z == "source"
      && (capture unit).x == 21 && (capture unit).y == "source"
      && not (unsafeHas "z" (capture unit))

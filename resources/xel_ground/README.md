# xel_ground

Puts a real object on the ground for what players [drop](../../docs/xel_core/inventory.md#on-the-ground): the thing
itself when there is only one kind of it, a small box for anything else. Without this resource there is the prompt alone.

Which object an item is, and how it lies there, is in `config.lua`.

## How it works, and the links it needs

No script of FasterMP can make an object. A resource can bring a map file, though, whose objects every game puts in the world,
and a resource with an `fxmanifest.lua` may write a file in its own folder. So `xel_ground` writes what lies where into one of
the six small resources in its `slots` folder, and restarts that one.

The server looks for resources in `resources` only, so each of the six needs a link there. `node tools/install.mjs` makes them.
By hand, on Windows, in the server's `resources` folder, for 1 to 6:

```text
mklink /J xel_ground_1 xel_ground\slots\1
```

On Linux: `ln -s xel_ground/slots/1 xel_ground_1`.

They are links, not copies: deleting what is **in** `xel_ground_1` deletes it in `xel_ground`. The server starts and stops
them by itself, and says so in its window at each drop.

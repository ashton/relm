// Index.res — Step 3: the render entrypoint. This is where "rendering" happens:
// build a vnode tree with JSX, then patch it into the DOM. Patch again on each
// update so Snabbdom diffs the new tree against the old one.

let patch = Snabbdom.init(
  [
    Snabbdom.classModule,
    Snabbdom.propsModule,
    Snabbdom.attributesModule,
    Snabbdom.styleModule,
    Snabbdom.eventListenersModule,
  ],
  {experimental: {"fragments": true}}, // needed because array/fragment produce fragment vnodes
)

module App = {
  @jsx.component
  let make = (~name) =>
    <div className="card" onClick={_ => Console.log("clicked")}>
      <h1>{Vdom.string("Hello " ++ name)}</h1>
    </div>
}

// first patch: against the real container element (typed as a vnode for the shared patch fn)
let container: Snabbdom.vnode = %raw(`document.getElementById("app")`)
let tree = ref(patch(container, <App name="world" />))

// later, on state change: patch the new tree against the previous vnode → Snabbdom
// diffs and applies the minimal DOM mutations.
let rerender = name => tree := patch(tree.contents, <App name />)

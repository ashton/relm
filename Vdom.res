// Vdom.res — the module the compiler calls for every JSX expression.
// Point rescript.json at it:  { "jsx": { "version": 4, "module": "Vdom" } }
// The `Snabbdom` module comes from the `rescript-snabbdom` dependency.

type element = Snabbdom.vnode
type component<'props> = 'props => element
type componentLike<'props, 'return> = 'props => 'return
type fragmentProps = {children?: element}

// --- uppercase <Foo/> : apply the component ---
let jsx = (comp: component<'props>, props: 'props): element => comp(props)
let jsxs = jsx
let jsxKeyed = (comp, props, ~key as _: option<string>=?, _: unit) => comp(props)
let jsxsKeyed = jsxKeyed

// --- fragments <>…</> and {list->…->Vdom.array} ---
let jsxFragment: component<fragmentProps> = props =>
  switch props.children {
  | Some(el) => el
  | None => Snabbdom.fragment([])
  }

// text is NOT auto-wrapped; snabbdom accepts raw strings as children,
// so a string flows through as an element unchanged (zero-cost, like React.string)
external string: string => element = "%identity"
let array = els => Snabbdom.fragment(els)

// normalize a `children` value (single element, or an array of them) into a vnode array
let normalizeChildren = (children: option<element>): array<element> =>
  switch children {
  | None => []
  | Some(c) => Array.isArray(c) ? c->(Obj.magic: element => array<element>) : [c]
  }

// --- lowercase <div/> : route flat props into Snabbdom's structured data, then call h ---
module Elements = {
  type props = {
    children?: element,
    key?: string,
    className?: string,
    id?: string,
    href?: string,
    style?: Dict.t<string>,
    onClick?: Dom.event => unit,
    // …extend with every host attribute/handler you want to allow
  }

  let make = (tag: string, props: props): element => {
    let raw = props->(Obj.magic: props => Dict.t<'a>)
    let data = Dict.make()
    let attrs = Dict.make()
    let on = Dict.make()

    raw->Dict.forEachWithKey((value, key) =>
      switch key {
      | "children" => ()
      | "key" => data->Dict.set("key", value)
      | "style" => data->Dict.set("style", value)
      | "className" => attrs->Dict.set("class", value)
      | k if k->String.startsWith("on") && k->String.length > 2 =>
        // onClick → "click"
        let event =
          (k->String.charAt(2)->String.toLowerCase) ++ k->String.sliceToEnd(~start=3)
        on->Dict.set(event, value)
      | k => attrs->Dict.set(k, value)
      }
    )
    if attrs->Dict.toArray->Array.length > 0 {
      data->Dict.set("attrs", attrs->Obj.magic)
    }
    if on->Dict.toArray->Array.length > 0 {
      data->Dict.set("on", on->Obj.magic)
    }

    Snabbdom.h(tag, data->(Obj.magic: Dict.t<'a> => Snabbdom.vnodeData), normalizeChildren(props.children))
  }

  let jsx = make
  let jsxs = make
  let jsxKeyed = (tag, props, ~key as _=?, _) => make(tag, props)
  let jsxsKeyed = jsxKeyed
}

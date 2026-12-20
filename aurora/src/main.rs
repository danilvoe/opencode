//! MVP-приложение Rune для ОС Аврора: окно, заголовок, подпись и кнопка-счётчик
//! на CPU-рендере (`CpuFirst::Only`).
//!
//! Назначение — проверить на эмуляторе AuroraOS-5.2.0.180 (x86_64) запуск
//! окна через форк Rune (`wl_shell`), отрисовку CPU-растеризатором и обработку
//! касаний/кликов. В UI намеренно нет GPU-only элементов (blur, shader,
//! drop_shadow, mask_linear, motion_blur, backdrop_blur, native_surface,
//! поворотов не на 90°, Slug-сглаживания шрифтов).
//!
//! Проверка: `cargo clippy --no-deps --target x86_64-unknown-linux-gnu -- -D warnings`.

#![forbid(unsafe_code)]

use rune::tok;
use rune::{App, AppSpec, Color, CpuFirst, Cx, El, TextStyle, col, el, text};

const TITLE: &str = "Rune on Aurora";
const SUBTITLE: &str = "OpenCode MVP / CPU renderer";
const WINDOW_SIZE: (f32, f32) = (360.0, 640.0);

#[derive(Default)]
struct State {
    taps: u32,
}

fn view(s: &State, _cx: &mut Cx<State>) -> El {
    let t = tok::theme(true);
    let accent = tok::accent(0, true);
    let title = text(TITLE)
        .font(TextStyle::new(28.0, 700.0))
        .color(t.text);
    let subtitle = text(SUBTITLE)
        .font(TextStyle::new(15.0, 400.0))
        .color(t.text_secondary);
    let label = format!("Taps: {}", s.taps);
    let button_label = text(label.clone())
        .font(TextStyle::new(30.0, 700.0))
        .color(Color::WHITE);
    // Только базовые `el`/`col`/`text`: скруглённый прямоугольник с заливкой,
    // без теней, размытий и шейдеров, которые требуют GPU.
    let button = el()
        .key("tap-counter")
        .role("button")
        .label(format!("Tap counter, {label}"))
        .focusable(true)
        .size(300.0, 96.0)
        .radius(20.0)
        .fill(accent)
        .on_press(|s: &mut State| {
            s.taps += 1;
            eprintln!("RUNE_AURORA_MVP_TAP {}", s.taps);
        })
        .child(col().w_full().h_full().center().child(button_label));
    col()
        .w_full()
        .h_full()
        .center()
        .gap(20.0)
        .padding(24.0)
        .fill(t.bg)
        .child(title)
        .child(subtitle)
        .child(button)
}

fn main() {
    eprintln!(
        "RUNE_AURORA_MVP_START version={} window={}x{} renderer=cpu-only",
        env!("CARGO_PKG_VERSION"),
        WINDOW_SIZE.0,
        WINDOW_SIZE.1
    );
    for key in ["WAYLAND_DISPLAY", "XDG_RUNTIME_DIR", "HOME"] {
        let value = std::env::var(key).unwrap_or_else(|_| "<unset>".into());
        eprintln!("RUNE_AURORA_MVP_ENV {key}={value}");
    }
    // CPU-only включается только кодом: флага `--renderer cpu` у Rune нет.
    App::new(AppSpec::new(TITLE, WINDOW_SIZE, State::default, view))
        .cpu_first(CpuFirst::Only)
        .run();
}

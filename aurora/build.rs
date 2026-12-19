// Экспортирует `main` из ELF: этого требует бустер silica-qt5 и проверка
// rpm-validator (`Binary does not export main()`).
fn main() {
    println!("cargo:rustc-link-arg=-Wl,--export-dynamic");
}

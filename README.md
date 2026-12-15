# Terminal Portfolio

وب‌سایت پورتفولیو ترمینالی دوزبانه (فارسی/انگلیسی) با طراحی خط فرمان تعاملی.

A bilingual Persian/English terminal-style portfolio website with an interactive command-line interface.

## 🔗 لینک آنلاین / Live Demo

**[https://amirreza4710.github.io/terminal-portfolio/](https://amirreza4710.github.io/terminal-portfolio/)**

## ✨ امکانات / Features

- **دوزبانه / Bilingual**: فارسی (RTL) و انگلیسی (LTR) با تاریخ شمسی/میلادی
- **ترمینال تعاملی / Interactive terminal**: دستورات قابل تایپ با خروجی زنده
- **اسکیل‌ها / Skills**: نمایش درصد مهارت‌ها با میله‌های پیشرفت رنگی
- **پروژه‌ها / Projects**: کارت‌های پروژه با لینک و status
- **تم‌ها / Themes**: چند تم رنگی قابل تغییر
- **اطلاعات تماس / Contact**: لینک‌های مستقیم و کپی کلیپ‌بورد
- **CTA مشاوره / Consultation CTA**: دکمه اقدام برای مشاوره رایگان هوشمندسازی کسب‌وکار
- **تاریخ محلی / Local date**: ساعت و تاریخ به وقت کاربر

## 🚀 اجرای محلی / Local Run

فایل `portfolio.html` را مستقیم در مرورگر باز کنید:

```bash
start portfolio.html
```

یا از یک سرور ساده استفاده کنید:

```bash
python -m http.server 8000
```

سپس `http://localhost:8000/portfolio.html` را باز کنید.

## 📁 ساختار پروژه / Project Structure

```text
terminal-portfolio/
├── .github/
│   └── workflows/
│       └── deploy.yml  # کپی portfolio.html به index.html و انتشار در GitHub Pages
├── portfolio.html      # فایل منبع پورتفولیو
├── README.md           # مستندات
└── .gitignore
```

## 🛠 تکنولوژی‌ها / Tech Stack

- HTML5
- CSS3 (Flexbox, Grid, Animations)
- JavaScript (Vanilla)
- بدون هیچ وابستگی خارجی / Zero dependencies

## 📦 انتشار / Deployment

پروژه از طریق GitHub Actions (`.github/workflows/deploy.yml`) روی GitHub Pages منتشر می‌شود. با هر `push` به شاخه `main`، فایل `portfolio.html` به‌صورت خودکار به `_site/index.html` کپی شده و روی GitHub Pages دیپلوی می‌شود (منبع GitHub Pages در تنظیمات ریپو باید روی **GitHub Actions** قرار داده شود).

## 🤝 مشارکت / Contributing

1. ریپو را fork کنید
2. branch جدید بسازید
3. تغییرات را commit کنید
4. push کنید و Pull Request بسازید

## 📄 لایسنس / License

MIT License

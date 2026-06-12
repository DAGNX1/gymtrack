# 💪 GymTrack - تطبيق متابعة التمارين

<div align="center">

![Flutter](https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-0175C2?style=for-the-badge&logo=dart&logoColor=white)
![Firebase](https://img.shields.io/badge/Firebase-FFCA28?style=for-the-badge&logo=firebase&logoColor=black)
![Android](https://img.shields.io/badge/Android-3DDC84?style=for-the-badge&logo=android&logoColor=white)

تطبيق متكامل لمتابعة تمارين الجيم وتتبع التقدم الرياضي بشكل احترافي 🏋️‍♂️

</div>

---

## 📱 لقطات من التطبيق

| Splash Screen | Login | Home |
|:-:|:-:|:-:|
| ![Splash](screenshots/splash.png) | ![Login](screenshots/login.png) | ![Home](screenshots/home.png) |

| Weekly Plan | Workout | Profile |
|:-:|:-:|:-:|
| ![Plan](screenshots/plan.png) | ![Workout](screenshots/workout.png) | ![Profile](screenshots/profile.png) |

---

## ✨ المميزات الرئيسية

### 🔐 **نظام تسجيل دخول متكامل**
- تسجيل بالبريد الإلكتروني
- تسجيل عبر Google
- استعادة كلمة المرور
- حذف الحساب بشكل آمن

### 📋 **Onboarding ذكي**
- 9 خطوات لجمع بيانات المستخدم
- الجنس، تاريخ الميلاد، الوزن، الطول
- اختيار الهدف (بناء عضلات، حرق دهون، إلخ)
- تحديد عدد أيام التمرين الأسبوعية

### 📅 **خطة أسبوعية ذكية**
- تخصيص كامل لكل يوم
- إضافة/تعديل/حذف تمارين بسهولة
- إعادة ترتيب التمارين بالسحب
- تأجيل التمرين لأيام أخرى

### 💪 **تنفيذ التمرين**
- حفظ تلقائي لكل set
- استرجاع الجلسة لو خرج التطبيق
- Rest Timer ذكي
- مؤشرات بصرية للتقدم

### 📊 **إدارة شاملة للتمارين**
- 50+ تمرين افتراضي
- إضافة تمارين مخصصة
- تنظيم حسب العضلة المستهدفة
- ملاحظات لكل تمرين

### 🌐 **Offline-First Architecture**
- يعمل بدون إنترنت بشكل كامل
- مزامنة تلقائية مع السحابة عند الاتصال
- حفظ محلي + Firebase
- لا تفقد أي بيانات

### 🎨 **تصميم عصري**
- واجهة عربية كاملة (RTL)
- Dark Mode
- Animations سلسة
- Material Design 3

---

## 🛠️ التقنيات المستخدمة

### **Frontend:**
- **Flutter** - Cross-platform framework
- **Dart** - Programming language
- **Material Design 3** - UI design system

### **Backend:**
- **Firebase Authentication** - User management
- **Cloud Firestore** - Cloud database

### **Local Storage:**
- **SQLite (sqflite)** - Local database
- **SharedPreferences** - Settings storage

### **State Management:**
- **Provider** - State management solution

### **Architecture:**
- **Clean Architecture**
- **Offline-First Pattern**
- **Repository Pattern**

---

## 📂 هيكل المشروع
lib/
├── core/ # Core utilities & constants
│ ├── constants/
│ ├── theme/
│ └── Utils/
├── data/ # Data layer
│ ├── models/ # Data models
│ └── services/ # Services (DB, Auth, Sync)
├── Providers/ # State management
└── presentation/ # UI layer
├── Screens/ # All screens
└── widgets/ # Reusable widgets

---

## 🚀 البدء السريع

### المتطلبات:

- Flutter SDK 3.7.2 أو أعلى
- Dart SDK
- Android Studio / VS Code
- Android Emulator أو جهاز حقيقي
- حساب Firebase

### خطوات التثبيت:

1. **استنساخ المشروع:**
```bash
git clone https://github.com/YOUR_USERNAME/gymtrack.git
cd gymtrack
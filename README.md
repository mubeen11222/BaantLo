# BaantLo 🏠

> jo paas hai, wo baant lo

## Local setup

Copy `.env.example` to `.env.public` and fill in the Supabase URL and publishable key. Flutter packages this file in every app build. Keep database passwords and service credentials out of it. The private `.env` file is never required by Flutter.

Run `flutter pub get` and `flutter run -d chrome`. Apply migrations in order, including `supabase/migrations/006_marketplace_integrity.sql`, before enabling listing removal. Run `flutter test` for the mocked client suite.

BaantLo is a Flutter-based peer-to-peer rental marketplace that allows people to rent out items they own but rarely use, while helping others access those items at affordable rental prices.

## 💡 Idea

Many people have useful items sitting unused at home, such as:

- Drilling machines
- Ladders
- Speakers
- Projectors
- Cameras
- Camping equipment
- Sports equipment
- Power tools

Instead of leaving these items unused, owners can list them on BaantLo and earn extra income by renting them out.

People who need these items can find and rent them for a short period without having to purchase them.

## 🎯 Goals

- Allow users to list items for rent
- Allow users to browse available items
- Provide affordable rental options
- Help item owners earn additional income
- Create a simple local rental marketplace

## 🛠️ Tech Stack

- Flutter
- Dart
- Git
- GitHub

## 🚧 Project Status

BaantLo is currently under development as a Mobile Computing semester project.

### Current Progress

- [x] Flutter project initialized
- [x] Basic application structure
- [x] Initial UI setup
- [ ] Home screen
- [ ] Product listing
- [ ] Product details
- [ ] Search and categories
- [ ] Add item for rent
- [ ] Rental booking
- [ ] User authentication
- [ ] Backend integration

## 📱 Planned Features

### Users
- Sign up / Login
- Browse rental items
- Search and filter items
- View item details
- Select rental dates
- Manage rentals
- Manage profile

### Item Owners
- Add items
- Upload item images
- Set rental price
- Edit listings
- Manage rental requests

## 📂 Project Structure

```text
lib/
├── screens/
├── widgets/
├── models/
├── data/
└── theme/

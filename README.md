# Kura

Kura is an iPhone app for tracking calories and macros. Take a photo of a meal, and it names each food and fills in the nutrition. It also keeps track of fasts, diet plans and water.

It was built for the 2025 Congressional App Challenge.

## What it does

- **Photo logging.** One GPT-4o call names the foods in the photo. Another call for each food returns calories, protein, carbs, fat, fiber, sugar and sodium per 100 grams as JSON, which decodes into Swift types.
- **Food log.** Meals are grouped into breakfast, lunch, dinner and snack, and count toward the calorie and macro goals in your diet plan. You can also type a food in yourself.
- **Calorie goal.** Onboarding suggests one from your height, weight, age, gender and activity level, using the revised Harris-Benedict equation.
- **Fasts and diet plans.** Six kinds of fast that you can pause and resume. Fourteen preset diets, plus one you set up yourself.
- **Water, calendar and stats.** Log a glass or any amount you type, look back at any day, and see your fasts and calories in Swift Charts.
- **Apple Health.** The Fitness tab reads steps, active calories, heart rate and workouts.
- **AI coach.** Ask about your own numbers, or get ideas for what to eat today.

SwiftData stores your log on the phone. There is no account to create.

## Run it

You need Xcode 16.4 or newer, and an [OpenAI API key](https://platform.openai.com/api-keys) for the AI features. OpenAI charges your account for each request.

1. Clone the repo.

   ```bash
   git clone https://github.com/aShah2025/Kura.git
   cd Kura
   ```

2. Make your own `Secrets.plist`.

   ```bash
   cp Secrets.example.plist Kura/Config/Secrets.plist
   ```

   Open the new file and replace `your-openai-key` with your key. Git ignores this file, so the key stays on your Mac.

3. Open `Kura.xcodeproj`, pick a simulator and press Run.

The simulator has no camera, so Take Photo opens its photo library instead. Drag a picture of food onto the simulator to add it there. To take photos, run Kura on an iPhone with iOS 18.5 or newer. To install it on your iPhone, choose your own team and a new bundle identifier under Signing & Capabilities.

Without a key the app still builds and runs. Photo logging, the coach and the meal ideas show an error until you add one.

## Don't ship your key

Xcode copies `Secrets.plist` into the app, so anyone with a copy of the app can pull the key out of it. That is fine on your own phone. Before you give Kura to anyone else, move the OpenAI calls to a small server that holds the key.

## What leaves your phone

Everything here goes to OpenAI, and only when you use the feature.

- Photo logging sends the meal photo.
- The coach and the meal ideas send your age, gender, goals and recent food. They leave out the name in your profile.
- The coach also sends your height, weight, diet plan, fasting history and what you type in the chat.
- The meal ideas also send your food restrictions, today's water and today's activity from Apple Health.

## Not finished

- Kura saves every food from a photo as one 100 gram serving. It doesn't estimate portion size yet, so check the calories for anything big.
- The confidence figure on photo results is a fixed 85%, not a measurement.
- Strava, offline food recognition and nutrition label scanning have code but no working way in.
- `KuraWidgets` holds a Live Activity for fasts. The project has no widget target yet, so Xcode doesn't build it.
- The notification switches don't schedule anything.

## Credits

Built by [aShah2025](https://github.com/aShah2025) and [Rishith Chennupati](https://rishithc.com), with help from Claude Code.

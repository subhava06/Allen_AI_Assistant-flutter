import 'package:allen/feature_box.dart';
import 'package:allen/openai_service.dart';
import 'package:allen/pallete.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:speech_to_text/speech_recognition_result.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final speechToText = SpeechToText();
  final flutterTts = FlutterTts();

  String? generatedContent;
  String? generatedImageUrl;
  String lastWords = '';

  final OpenAiService openAIService = OpenAiService();

  @override
  void initState() {
    super.initState();
    initSpeechToText();
    initTextToSpeech();
  }

  Future<void> initTextToSpeech() async {
    await flutterTts.setLanguage("en-US");
    await flutterTts.setPitch(1.0);
    await flutterTts.setSpeechRate(0.5);
    flutterTts.setErrorHandler((msg) {
      print("TTS error: $msg");
    });
    print("TTS initialized");
  }

  Future<void> initSpeechToText() async {
    bool initialized = await speechToText.initialize(
      onError: (errorNotification)=> print('STT init error:$errorNotification'),
      onStatus: (status) => print('STT status : $status'),
    );
    if(!initialized) {
      print("Speech to text initialization failed");
    }
    setState(() {});
  }

  Future<void> startListening() async {
    setState(() {
      lastWords = ''; //clear lastwords when new recognition
    });
    await speechToText.listen(
      onResult: onSpeechResult,
      localeId: 'en_US',
    );
    setState(() {}); // to update mic icon if isListening changed
  }

  Future<void> stopListening() async {
    await speechToText.stop();
  }

  void onSpeechResult(SpeechRecognitionResult result) {
    print("onSpeechResult: recognizedWords: '${result
        .recognizedWords}',finalResult: ${result.finalResult}");

      setState(() {
        lastWords = result.recognizedWords;
        print("onSpeechResult: Updated lastWords to: '$lastWords'");
      });

  }

  Future<void> systemSpeak(String content) async {
    await flutterTts.speak(content);
  }

  @override
  void dispose() {
    speechToText.stop();
    flutterTts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Allen"),
        centerTitle: true,
        leading: Icon(Icons.menu),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            Stack(
              children: [
                Center(
                  child: Container(
                    height: 120,
                    width: 120,
                    margin: EdgeInsets.only(top: 4),
                    decoration: BoxDecoration(
                      color: Pallete.assistantCircleColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                Container(
                  height: 123,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    image: DecorationImage(
                        image: AssetImage('assets/images/chat-bot.png')),
                  ),
                ),
              ],
            ),
            Visibility(
              visible: generatedImageUrl == null,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                margin: EdgeInsets.symmetric(horizontal: 40).copyWith(top: 30),
                decoration: BoxDecoration(
                  border: Border.all(),
                  color: Pallete.whiteColor,
                  borderRadius:
                  BorderRadius.circular(20).copyWith(topLeft: Radius.zero),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Text(
                    generatedContent == null
                        ? "Namaste! How can I assist you today?"
                        : generatedContent!,
                    style: TextStyle(
                      color: Pallete.mainFontColor,
                      fontFamily: 'Cera Pro',
                      fontSize: generatedContent == null ? 25 : 18,
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(height: 10),
            if (generatedImageUrl != null)
              Padding(
                padding: EdgeInsets.all(10),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Image.network(generatedImageUrl!),
                ),
              ),
            Visibility(
              visible: generatedContent == null && generatedImageUrl == null,
              child: Container(
                padding: EdgeInsets.all(10),
                alignment: Alignment.centerLeft,
                margin: EdgeInsets.only(left: 22, top: 10),
                child: Text(
                  'Here are a few features',
                  style: TextStyle(
                    fontFamily: 'Cera Pro',
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Pallete.mainFontColor,
                  ),
                ),
              ),
            ),
            Visibility(
              visible: generatedContent == null && generatedImageUrl == null,
              child: Column(
                children: [
                  FeatureBox(
                    color: Pallete.firstSuggestionBoxColor,
                    headerText: 'ChatGPT',
                    descriptionText:
                    'A smarter way to stay organized and informed with ChatGPT',
                  ),
                  FeatureBox(
                    color: Pallete.secondSuggestionBoxColor,
                    headerText: 'Dall-E',
                    descriptionText:
                    'Get creative and create art with your personal assistant Dall-E',
                  ),
                  FeatureBox(
                    color: Pallete.thirdSuggestionBoxColor,
                    headerText: 'Smart Voice Assistant',
                    descriptionText:
                    'Get the best of both worlds with a voice assistant powered by Dall-E and ChatGPT',
                  ),
                  FeatureBox(
                    color: Pallete.secondSuggestionBoxColor,
                    headerText: 'Your input speech',
                    descriptionText: lastWords,
                  )
                ],
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Pallete.firstSuggestionBoxColor,
        onPressed: () async {
          print("FAB pressed. Current listening: ${speechToText.isListening}, hasPermission: ${await speechToText.hasPermission}, lastWords: '$lastWords'");
          print("Listening state: \${speechToText.isListening}");
          print("Recognized words: \$lastWords");

          if (await speechToText.hasPermission && !speechToText.isListening) {
            await startListening();
          }
          else if (speechToText.isListening) {
            await stopListening();
            if (lastWords.trim().isEmpty)
            { print("lastwords is empty, skipping api calls.");
            return;}
            print("Attempting to call OpenAI with: $lastWords");
            final speech = await openAIService.isArtPromptAPI(lastWords);
            print("OpenAI final response: \$speech");



            if (speech.contains('https')) {
              setState(() {
                generatedImageUrl = speech;
                generatedContent = null;
              });
            } else {
              setState(() {
                generatedImageUrl = null;
                generatedContent = speech;
              });
              await systemSpeak(speech);
            }
          } else {
            initSpeechToText();
          }
        },


        child: Icon(speechToText.isListening ? Icons.stop : Icons.mic),
      ),
    );
  }
}

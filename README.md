# SwiftUI: Advance Text-To-Speech 


A demo on using `AVSpeechSynthesizer` to perform Text-to-speech.


## Basic Speaking
- Speak a simple string of text and optionally configure some speech parameters such as voice and rate.
- Speak using SSML (Speech Synthesis Markup Language) to configure speech properties for different parts of a text.
- Control speech such as pausing, resuming, and cancelling.
- Manage Voices. Get available ones, enable personal voices, and monitor changes in available voices.
- Monitor speech synthesizer state, the starts and finishes of  utterances (texts), and which part of text (word) is being spoken.


## Advance: Directing speech output To Buffer
- Get the audio buffer of the generated speech
- Process the buffer: 
    - Mixing to add some effects
    - Recording to file. Both the audio before processing and after.


For more details, please check out my article: [SwiftUI: Text-To-Speech And Beyond](https://medium.com/@itsuki.enjoy/swiftui-text-to-speech-and-beyond-72822395fed3)

![](./demo.gif)


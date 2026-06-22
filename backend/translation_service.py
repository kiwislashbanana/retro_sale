from deep_translator import GoogleTranslator, exceptions
import logging

logger = logging.getLogger(__name__)

class TranslationService:
    """Service for translating text to English using deep-translator"""
    
    SUPPORTED_LANGUAGES = {
        'en': 'english',
        'ru': 'russian',
        'zh': 'chinese',
        'kk': 'kazakh',
        'ja': 'japanese',
        'ko': 'korean',
        'es': 'spanish',
        'fr': 'french',
        'de': 'german',
    }
    
    @staticmethod
    def translate_to_english(text: str, source_language: str = 'auto') -> str:
        """
        Translate text to English
        
        Args:
            text: Text to translate
            source_language: Language code (e.g., 'ru', 'zh', 'kk'). 
                           Use 'auto' for automatic detection.
        
        Returns:
            Translated text in English
        """
        if not text or not text.strip():
            return text
        
        try:
            # If text is already in English, return as is
            if source_language == 'en' or (source_language == 'auto' and text.isascii()):
                return text
            
            # Translate using Google Translator
            translator = GoogleTranslator(source_language=source_language, target_language='en')
            translated_text = translator.translate(text)
            
            logger.info(f"Successfully translated text from {source_language} to English")
            return translated_text
            
        except exceptions.LanguageNotSupportedException:
            logger.warning(f"Language {source_language} not supported, returning original text")
            return text
        except exceptions.TranslationNotFound:
            logger.warning(f"Translation not found for text, returning original text")
            return text
        except Exception as e:
            logger.error(f"Translation error: {str(e)}, returning original text")
            return text
    
    @staticmethod
    def detect_language(text: str) -> str:
        """
        Detect the language of the given text
        
        Args:
            text: Text to detect language for
        
        Returns:
            Language code (e.g., 'en', 'ru', 'zh')
        """
        try:
            from deep_translator import detect
            detected_lang = detect(text)
            logger.info(f"Detected language: {detected_lang}")
            return detected_lang
        except Exception as e:
            logger.error(f"Language detection error: {str(e)}, defaulting to 'en'")
            return 'en'
    
    @staticmethod
    def translate_list_to_english(texts: list[str], source_language: str = 'auto') -> list[str]:
        """
        Translate a list of texts to English
        
        Args:
            texts: List of texts to translate
            source_language: Language code or 'auto' for automatic detection
        
        Returns:
            List of translated texts
        """
        return [TranslationService.translate_to_english(text, source_language) for text in texts]

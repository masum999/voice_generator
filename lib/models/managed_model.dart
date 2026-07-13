enum ModelKind { llm, tts }

/// Metadata for a downloadable/importable on-device model.
class ManagedModel {
  const ManagedModel({
    required this.id,
    required this.name,
    required this.kind,
    required this.fileName,
    this.url,
    this.sizeBytes = 0,
    this.quantization = '',
    this.languages = const ['en'],
    this.minRamGb = 2,
    this.version = '',
    this.extraFiles = const {},
  });

  final String id;
  final String name;
  final ModelKind kind;

  /// File name of the primary model file inside the models directory.
  final String fileName;

  /// Optional download URL (Hugging Face etc.). Import from local file is
  /// always available, so the app works with no internet at all.
  final String? url;
  final int sizeBytes;
  final String quantization;
  final List<String> languages;
  final int minRamGb;
  final String version;

  /// Additional files required by the model (e.g. Piper `tokens.txt`),
  /// keyed by target file name → download URL.
  final Map<String, String> extraFiles;

  /// Curated catalog of small models that fit the 6 GB RAM target.
  static const catalog = <ManagedModel>[
    ManagedModel(
      id: 'qwen2.5-1.5b-q4',
      name: 'Qwen2.5 1.5B Instruct (Q4_K_M)',
      kind: ModelKind.llm,
      fileName: 'qwen2.5-1.5b-instruct-q4_k_m.gguf',
      url:
          'https://huggingface.co/Qwen/Qwen2.5-1.5B-Instruct-GGUF/resolve/main/qwen2.5-1.5b-instruct-q4_k_m.gguf',
      sizeBytes: 1120000000,
      quantization: 'Q4_K_M',
      languages: ['en', 'zh', 'multi'],
      minRamGb: 3,
      version: '2.5',
    ),
    ManagedModel(
      id: 'gemma-2-2b-q4',
      name: 'Gemma 2 2B Instruct (Q4_K_M)',
      kind: ModelKind.llm,
      fileName: 'gemma-2-2b-it-Q4_K_M.gguf',
      url:
          'https://huggingface.co/bartowski/gemma-2-2b-it-GGUF/resolve/main/gemma-2-2b-it-Q4_K_M.gguf',
      sizeBytes: 1710000000,
      quantization: 'Q4_K_M',
      languages: ['en', 'multi'],
      minRamGb: 4,
      version: '2',
    ),
    ManagedModel(
      id: 'llama-3.2-1b-q4',
      name: 'Llama 3.2 1B Instruct (Q4_K_M)',
      kind: ModelKind.llm,
      fileName: 'Llama-3.2-1B-Instruct-Q4_K_M.gguf',
      url:
          'https://huggingface.co/bartowski/Llama-3.2-1B-Instruct-GGUF/resolve/main/Llama-3.2-1B-Instruct-Q4_K_M.gguf',
      sizeBytes: 808000000,
      quantization: 'Q4_K_M',
      languages: ['en', 'multi'],
      minRamGb: 2,
      version: '3.2',
    ),
    ManagedModel(
      id: 'piper-libritts-multi',
      name: 'Piper LibriTTS (904 voices, medium)',
      kind: ModelKind.tts,
      fileName: 'en_US-libritts_r-medium.onnx',
      url:
          'https://huggingface.co/rhasspy/piper-voices/resolve/main/en/en_US/libritts_r/medium/en_US-libritts_r-medium.onnx',
      sizeBytes: 77000000,
      quantization: 'fp32',
      languages: ['en'],
      minRamGb: 1,
      version: '1.0',
      extraFiles: {
        'en_US-libritts_r-medium.onnx.json':
            'https://huggingface.co/rhasspy/piper-voices/resolve/main/en/en_US/libritts_r/medium/en_US-libritts_r-medium.onnx.json',
      },
    ),
  ];
}

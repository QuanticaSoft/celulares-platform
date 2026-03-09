import { Injectable, Logger, BadRequestException } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { Area } from '../contacts/entities/contact.entity';

export interface ExtractedContactData {
  nombre: string | null;
  numeroCelular: string | null;
  area: Area | null;
  confianza: 'alta' | 'media' | 'baja';
  datosCompletos: boolean;
  rawResponse: string;
}

@Injectable()
export class AiProcessingService {
  private readonly logger = new Logger(AiProcessingService.name);
  private readonly aiProvider: string;

  constructor(private readonly configService: ConfigService) {
    this.aiProvider = configService.get('AI_PROVIDER', 'gemini');
  }

  async extractContactFromImage(
    imageBuffer: Buffer,
    mimeType: string,
  ): Promise<ExtractedContactData> {
    this.logger.log(`Procesando imagen con proveedor: ${this.aiProvider}`);

    if (this.aiProvider === 'openai') {
      return this.extractWithOpenAI(imageBuffer, mimeType);
    }

    return this.extractWithGemini(imageBuffer, mimeType);
  }

  private async extractWithGemini(
    imageBuffer: Buffer,
    mimeType: string,
  ): Promise<ExtractedContactData> {
    const apiKey = this.configService.get('GEMINI_API_KEY');

    if (!apiKey) {
      throw new BadRequestException(
        'GEMINI_API_KEY no configurada. Configure la variable de entorno.',
      );
    }

    const { GoogleGenerativeAI } = await import('@google/generative-ai');
    const genAI = new GoogleGenerativeAI(apiKey);
    const model = genAI.getGenerativeModel({ model: 'gemini-1.5-flash' });

    const prompt = this.buildPrompt();
    const imagePart = {
      inlineData: {
        data: imageBuffer.toString('base64'),
        mimeType,
      },
    };

    const result = await model.generateContent([prompt, imagePart]);
    const responseText = result.response.text();

    return this.parseAIResponse(responseText);
  }

  private async extractWithOpenAI(
    imageBuffer: Buffer,
    mimeType: string,
  ): Promise<ExtractedContactData> {
    const apiKey = this.configService.get('OPENAI_API_KEY');

    if (!apiKey) {
      throw new BadRequestException(
        'OPENAI_API_KEY no configurada. Configure la variable de entorno.',
      );
    }

    const OpenAI = (await import('openai')).default;
    const openai = new OpenAI({ apiKey });

    const base64Image = imageBuffer.toString('base64');
    const prompt = this.buildPrompt();

    const response = await openai.chat.completions.create({
      model: 'gpt-4o',
      messages: [
        {
          role: 'user',
          content: [
            { type: 'text', text: prompt },
            {
              type: 'image_url',
              image_url: { url: `data:${mimeType};base64,${base64Image}` },
            },
          ],
        },
      ],
      max_tokens: 500,
    });

    const responseText = response.choices[0]?.message?.content || '';
    return this.parseAIResponse(responseText);
  }

  private buildPrompt(): string {
    return `Analiza esta imagen y extrae información de contacto de celular.

Busca en la imagen:
1. Nombre completo de la persona
2. Número de celular/teléfono
3. Área o categoría (si se puede inferir del contexto)

Responde ÚNICAMENTE con un JSON válido con esta estructura exacta:
{
  "nombre": "Nombre Apellido o null si no se encuentra",
  "numero_celular": "número solo dígitos y + si aplica, o null",
  "area": "Mercado | Hobby | Otro",
  "confianza": "alta | media | baja"
}

Reglas:
- Si no encuentras nombre, usa null
- Si no encuentras número, usa null
- Para área: usa "Mercado" si parece contexto comercial/ventas, "Hobby" si es recreativo/personal, "Otro" en caso de duda
- Confianza: "alta" si los datos son claros, "media" si hay algo de incertidumbre, "baja" si es difícil de leer
- NO incluyas explicaciones, SOLO el JSON`;
  }

  private parseAIResponse(rawResponse: string): ExtractedContactData {
    this.logger.debug(`Respuesta IA: ${rawResponse}`);

    try {
      // Extraer JSON de la respuesta (puede venir con markdown ```json)
      const jsonMatch = rawResponse.match(/\{[\s\S]*\}/);
      if (!jsonMatch) {
        throw new Error('No se encontró JSON en la respuesta');
      }

      const parsed = JSON.parse(jsonMatch[0]);

      const nombre = parsed.nombre && parsed.nombre !== 'null' ? String(parsed.nombre).trim() : null;
      const numeroCelular =
        parsed.numero_celular && parsed.numero_celular !== 'null'
          ? String(parsed.numero_celular).trim()
          : null;

      let area: Area | null = null;
      const areaRaw = parsed.area?.toString().trim();
      if (areaRaw === 'Mercado') area = Area.MERCADO;
      else if (areaRaw === 'Hobby') area = Area.HOBBY;
      else if (areaRaw === 'Otro') area = Area.OTRO;
      else area = Area.OTRO;

      const confianza = ['alta', 'media', 'baja'].includes(parsed.confianza)
        ? parsed.confianza
        : 'baja';

      return {
        nombre,
        numeroCelular,
        area,
        confianza,
        datosCompletos: !!nombre && !!numeroCelular,
        rawResponse,
      };
    } catch (error) {
      this.logger.error('Error parseando respuesta de IA', error);
      return {
        nombre: null,
        numeroCelular: null,
        area: null,
        confianza: 'baja',
        datosCompletos: false,
        rawResponse,
      };
    }
  }
}

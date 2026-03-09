import {
  Injectable,
  Logger,
  BadRequestException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { AiProcessingService } from '../ai-processing/ai-processing.service';
import { ContactsService } from '../contacts/contacts.service';
import { OrigenRegistro, Area } from '../contacts/entities/contact.entity';
import { join } from 'path';
import { existsSync, mkdirSync } from 'fs';

export interface ProcessImageResult {
  success: boolean;
  datosExtraidos: {
    nombre: string | null;
    numeroCelular: string | null;
    area: Area | null;
    confianza: string;
    datosCompletos: boolean;
  };
  contacto: any | null;
  created: boolean;
  requiereCorreccion: boolean;
  imagenUrl: string;
  mensaje: string;
}

@Injectable()
export class UploadsService {
  private readonly logger = new Logger(UploadsService.name);
  private readonly uploadsDir: string;

  constructor(
    private readonly aiService: AiProcessingService,
    private readonly contactsService: ContactsService,
    private readonly configService: ConfigService,
  ) {
    this.uploadsDir = configService.get('UPLOADS_DIR', './uploads');
    this.ensureUploadsDir();
  }

  private ensureUploadsDir() {
    const fullPath = join(process.cwd(), this.uploadsDir);
    if (!existsSync(fullPath)) {
      mkdirSync(fullPath, { recursive: true });
    }
  }

  async processScreenshot(file: Express.Multer.File): Promise<ProcessImageResult> {
    if (!file) {
      throw new BadRequestException('No se recibió ningún archivo');
    }

    const allowedMimes = ['image/jpeg', 'image/png', 'image/webp', 'image/gif'];
    if (!allowedMimes.includes(file.mimetype)) {
      throw new BadRequestException(
        `Tipo de archivo no permitido: ${file.mimetype}. Use: JPEG, PNG, WEBP o GIF`,
      );
    }

    const imagenUrl = `/uploads/${file.filename}`;
    this.logger.log(`Procesando screenshot: ${file.originalname} -> ${imagenUrl}`);

    let datosExtraidos: any;
    let procesamientoError: string | null = null;

    try {
      datosExtraidos = await this.aiService.extractContactFromImage(
        file.buffer || require('fs').readFileSync(file.path),
        file.mimetype,
      );
    } catch (error) {
      this.logger.error('Error en procesamiento IA', error);
      procesamientoError = error.message;
      return {
        success: false,
        datosExtraidos: {
          nombre: null,
          numeroCelular: null,
          area: null,
          confianza: 'baja',
          datosCompletos: false,
        },
        contacto: null,
        created: false,
        requiereCorreccion: true,
        imagenUrl,
        mensaje: `Error al procesar imagen con IA: ${error.message}. Puede registrar manualmente.`,
      };
    }

    // Si faltan datos críticos, retornar para corrección manual
    if (!datosExtraidos.datosCompletos) {
      return {
        success: false,
        datosExtraidos: {
          nombre: datosExtraidos.nombre,
          numeroCelular: datosExtraidos.numeroCelular,
          area: datosExtraidos.area,
          confianza: datosExtraidos.confianza,
          datosCompletos: false,
        },
        contacto: null,
        created: false,
        requiereCorreccion: true,
        imagenUrl,
        mensaje: 'La IA no pudo extraer todos los datos. Complete la información manualmente.',
      };
    }

    // Guardar o actualizar el contacto
    const { contact, created } = await this.contactsService.upsertByNumeroCelular({
      nombre: datosExtraidos.nombre,
      numeroCelular: datosExtraidos.numeroCelular,
      area: datosExtraidos.area || Area.OTRO,
      origenRegistro: OrigenRegistro.SCREENSHOT,
      imagenUrl,
      fechaCreacion: new Date().toISOString(),
    });

    return {
      success: true,
      datosExtraidos: {
        nombre: datosExtraidos.nombre,
        numeroCelular: datosExtraidos.numeroCelular,
        area: datosExtraidos.area,
        confianza: datosExtraidos.confianza,
        datosCompletos: true,
      },
      contacto: contact,
      created,
      requiereCorreccion: false,
      imagenUrl,
      mensaje: created
        ? 'Contacto creado exitosamente desde screenshot'
        : 'Contacto actualizado exitosamente desde screenshot',
    };
  }

  async saveImageAndGetUrl(file: Express.Multer.File): Promise<string> {
    return `/uploads/${file.filename}`;
  }
}

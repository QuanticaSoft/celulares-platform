import {
  Injectable,
  NotFoundException,
  ConflictException,
  Logger,
} from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository, Like, ILike } from 'typeorm';
import { Contact, OrigenRegistro } from './entities/contact.entity';
import { CreateContactDto } from './dto/create-contact.dto';
import { UpdateContactDto } from './dto/update-contact.dto';
import { SearchContactDto } from './dto/search-contact.dto';

@Injectable()
export class ContactsService {
  private readonly logger = new Logger(ContactsService.name);

  constructor(
    @InjectRepository(Contact)
    private readonly contactRepository: Repository<Contact>,
  ) {}

  async create(dto: CreateContactDto): Promise<Contact> {
    const existente = await this.findByNumeroCelular(dto.numeroCelular);

    if (existente) {
      throw new ConflictException({
        message: 'Ya existe un contacto con ese número celular',
        contactoExistente: existente,
      });
    }

    const contact = this.contactRepository.create({
      ...dto,
      fechaCreacion: dto.fechaCreacion
        ? new Date(dto.fechaCreacion)
        : new Date(),
      origenRegistro: dto.origenRegistro || OrigenRegistro.MANUAL,
    });

    return this.contactRepository.save(contact);
  }

  async upsertByNumeroCelular(dto: CreateContactDto): Promise<{ contact: Contact; created: boolean }> {
    const existente = await this.findByNumeroCelular(dto.numeroCelular);

    if (existente) {
      const actualizado = await this.update(existente.id, dto);
      return { contact: actualizado, created: false };
    }

    const nuevo = await this.create(dto).catch(async (err) => {
      // Por si hay race condition, intentar actualizar
      if (err instanceof ConflictException) {
        const reintento = await this.findByNumeroCelular(dto.numeroCelular);
        if (reintento) {
          const act = await this.update(reintento.id, dto);
          return act;
        }
      }
      throw err;
    });

    return { contact: nuevo, created: true };
  }

  async findAll(searchDto: SearchContactDto): Promise<{ data: Contact[]; total: number; page: number; limit: number }> {
    const page = Number(searchDto.page) || 1;
    const limit = Number(searchDto.limit) || 20;
    const skip = (page - 1) * limit;

    const where: any = {};

    if (searchDto.area) {
      where.area = searchDto.area;
    }

    let queryBuilder = this.contactRepository.createQueryBuilder('contact');

    if (searchDto.q) {
      queryBuilder = queryBuilder.where(
        '(contact.nombre ILIKE :q OR contact.numeroCelular ILIKE :q)',
        { q: `%${searchDto.q}%` },
      );
      if (searchDto.area) {
        queryBuilder = queryBuilder.andWhere('contact.area = :area', {
          area: searchDto.area,
        });
      }
    } else if (searchDto.area) {
      queryBuilder = queryBuilder.where('contact.area = :area', {
        area: searchDto.area,
      });
    }

    const [data, total] = await queryBuilder
      .orderBy('contact.createdAt', 'DESC')
      .skip(skip)
      .take(limit)
      .getManyAndCount();

    return { data, total, page, limit };
  }

  async findOne(id: string): Promise<Contact> {
    const contact = await this.contactRepository.findOne({ where: { id } });
    if (!contact) {
      throw new NotFoundException(`Contacto con id ${id} no encontrado`);
    }
    return contact;
  }

  async findByNumeroCelular(numeroCelular: string): Promise<Contact | null> {
    const normalizado = numeroCelular.replace(/[\s\-\(\)]/g, '');
    return this.contactRepository
      .createQueryBuilder('contact')
      .where("REPLACE(REPLACE(REPLACE(REPLACE(contact.numeroCelular, ' ', ''), '-', ''), '(', ''), ')', '') = :numero", {
        numero: normalizado,
      })
      .getOne();
  }

  async update(id: string, dto: UpdateContactDto): Promise<Contact> {
    const contact = await this.findOne(id);

    if (dto.numeroCelular && dto.numeroCelular !== contact.numeroCelular) {
      const duplicado = await this.findByNumeroCelular(dto.numeroCelular);
      if (duplicado && duplicado.id !== id) {
        throw new ConflictException(
          'Ya existe otro contacto con ese número celular',
        );
      }
    }

    Object.assign(contact, {
      ...dto,
      fechaCreacion: dto.fechaCreacion
        ? new Date(dto.fechaCreacion)
        : contact.fechaCreacion,
    });

    return this.contactRepository.save(contact);
  }

  async remove(id: string): Promise<void> {
    const contact = await this.findOne(id);
    await this.contactRepository.remove(contact);
  }

  async getStats(): Promise<any> {
    const total = await this.contactRepository.count();
    const porArea = await this.contactRepository
      .createQueryBuilder('contact')
      .select('contact.area', 'area')
      .addSelect('COUNT(*)', 'cantidad')
      .groupBy('contact.area')
      .getRawMany();

    const porOrigen = await this.contactRepository
      .createQueryBuilder('contact')
      .select('contact.origenRegistro', 'origen')
      .addSelect('COUNT(*)', 'cantidad')
      .groupBy('contact.origenRegistro')
      .getRawMany();

    return { total, porArea, porOrigen };
  }
}

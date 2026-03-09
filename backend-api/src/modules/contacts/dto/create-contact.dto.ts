import {
  IsString,
  IsNotEmpty,
  IsEnum,
  IsOptional,
  IsDateString,
  Matches,
  MaxLength,
} from 'class-validator';
import { Area, OrigenRegistro } from '../entities/contact.entity';

export class CreateContactDto {
  @IsString()
  @IsNotEmpty({ message: 'El nombre es requerido' })
  @MaxLength(255)
  nombre: string;

  @IsString()
  @IsNotEmpty({ message: 'El número celular es requerido' })
  @MaxLength(50)
  @Matches(/^[\d\s\+\-\(\)]+$/, {
    message: 'El número celular solo puede contener dígitos, espacios y +-()',
  })
  numeroCelular: string;

  @IsEnum(Area, {
    message: `El área debe ser uno de: ${Object.values(Area).join(', ')}`,
  })
  area: Area;

  @IsEnum(OrigenRegistro)
  @IsOptional()
  origenRegistro?: OrigenRegistro;

  @IsDateString()
  @IsOptional()
  fechaCreacion?: string;

  @IsString()
  @IsOptional()
  @MaxLength(500)
  imagenUrl?: string;

  @IsString()
  @IsOptional()
  notas?: string;
}

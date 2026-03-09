import { IsString, IsOptional, IsEnum } from 'class-validator';
import { Area } from '../entities/contact.entity';

export class SearchContactDto {
  @IsString()
  @IsOptional()
  q?: string;

  @IsEnum(Area)
  @IsOptional()
  area?: Area;

  @IsOptional()
  page?: number;

  @IsOptional()
  limit?: number;
}

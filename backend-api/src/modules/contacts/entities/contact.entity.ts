import {
  Entity,
  PrimaryGeneratedColumn,
  Column,
  CreateDateColumn,
  UpdateDateColumn,
  Index,
} from 'typeorm';

export enum Area {
  MERCADO = 'Mercado',
  HOBBY = 'Hobby',
  OTRO = 'Otro',
}

export enum OrigenRegistro {
  SCREENSHOT = 'screenshot',
  MANUAL = 'manual',
}

@Entity('contacts')
export class Contact {
  @PrimaryGeneratedColumn('uuid')
  id: string;

  @Column({ length: 255 })
  nombre: string;

  @Index({ unique: true })
  @Column({ name: 'numero_celular', length: 50 })
  numeroCelular: string;

  @Column({ name: 'fecha_creacion', type: 'date', nullable: true })
  fechaCreacion: Date;

  @Column({
    type: 'enum',
    enum: Area,
    default: Area.OTRO,
  })
  area: Area;

  @Column({
    name: 'origen_registro',
    type: 'enum',
    enum: OrigenRegistro,
    default: OrigenRegistro.MANUAL,
  })
  origenRegistro: OrigenRegistro;

  @Column({ name: 'imagen_url', nullable: true, length: 500 })
  imagenUrl: string;

  @Column({ name: 'notas', type: 'text', nullable: true })
  notas: string;

  @Column({ name: 'procesamiento_error', type: 'text', nullable: true })
  procesamientoError: string;

  @CreateDateColumn({ name: 'created_at' })
  createdAt: Date;

  @UpdateDateColumn({ name: 'updated_at' })
  updatedAt: Date;
}

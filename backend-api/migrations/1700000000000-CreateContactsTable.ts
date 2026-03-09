import { MigrationInterface, QueryRunner } from 'typeorm';

export class CreateContactsTable1700000000000 implements MigrationInterface {
  name = 'CreateContactsTable1700000000000';

  public async up(queryRunner: QueryRunner): Promise<void> {
    await queryRunner.query(`
      CREATE TYPE "public"."contacts_area_enum" AS ENUM('Mercado', 'Hobby', 'Otro')
    `);

    await queryRunner.query(`
      CREATE TYPE "public"."contacts_origen_registro_enum" AS ENUM('screenshot', 'manual')
    `);

    await queryRunner.query(`
      CREATE TABLE "contacts" (
        "id" uuid NOT NULL DEFAULT uuid_generate_v4(),
        "nombre" character varying(255) NOT NULL,
        "numero_celular" character varying(50) NOT NULL,
        "fecha_creacion" date,
        "area" "public"."contacts_area_enum" NOT NULL DEFAULT 'Otro',
        "origen_registro" "public"."contacts_origen_registro_enum" NOT NULL DEFAULT 'manual',
        "imagen_url" character varying(500),
        "notas" text,
        "procesamiento_error" text,
        "created_at" TIMESTAMP NOT NULL DEFAULT now(),
        "updated_at" TIMESTAMP NOT NULL DEFAULT now(),
        CONSTRAINT "PK_contacts_id" PRIMARY KEY ("id")
      )
    `);

    await queryRunner.query(`
      CREATE UNIQUE INDEX "IDX_contacts_numero_celular" ON "contacts" ("numero_celular")
    `);

    await queryRunner.query(`
      CREATE INDEX "IDX_contacts_area" ON "contacts" ("area")
    `);

    await queryRunner.query(`
      CREATE INDEX "IDX_contacts_origen" ON "contacts" ("origen_registro")
    `);
  }

  public async down(queryRunner: QueryRunner): Promise<void> {
    await queryRunner.query(`DROP INDEX "IDX_contacts_origen"`);
    await queryRunner.query(`DROP INDEX "IDX_contacts_area"`);
    await queryRunner.query(`DROP INDEX "IDX_contacts_numero_celular"`);
    await queryRunner.query(`DROP TABLE "contacts"`);
    await queryRunner.query(`DROP TYPE "public"."contacts_origen_registro_enum"`);
    await queryRunner.query(`DROP TYPE "public"."contacts_area_enum"`);
  }
}

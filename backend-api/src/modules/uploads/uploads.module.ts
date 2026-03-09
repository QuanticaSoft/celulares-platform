import { Module } from '@nestjs/common';
import { UploadsController } from './uploads.controller';
import { UploadsService } from './uploads.service';
import { AiProcessingModule } from '../ai-processing/ai-processing.module';
import { ContactsModule } from '../contacts/contacts.module';

@Module({
  imports: [AiProcessingModule, ContactsModule],
  controllers: [UploadsController],
  providers: [UploadsService],
})
export class UploadsModule {}

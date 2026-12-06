CREATE TABLE "PresetVrSpaces" (
	"presetId" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"name" text NOT NULL,
	"description" text,
	"worldModelAssetId" uuid NOT NULL,
	"navMeshAssetId" uuid NOT NULL,
	"previewAssetId" uuid,
	"createdByUserId" uuid,
	"createdAt" timestamp (3) DEFAULT now(),
	"updatedAt" timestamp (3)
);
--> statement-breakpoint
ALTER TABLE "PresetVrSpaces" ADD CONSTRAINT "PresetVrSpaces_worldModelAssetId_Assets_assetId_fk" FOREIGN KEY ("worldModelAssetId") REFERENCES "public"."Assets"("assetId") ON DELETE restrict ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "PresetVrSpaces" ADD CONSTRAINT "PresetVrSpaces_navMeshAssetId_Assets_assetId_fk" FOREIGN KEY ("navMeshAssetId") REFERENCES "public"."Assets"("assetId") ON DELETE restrict ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "PresetVrSpaces" ADD CONSTRAINT "PresetVrSpaces_previewAssetId_Assets_assetId_fk" FOREIGN KEY ("previewAssetId") REFERENCES "public"."Assets"("assetId") ON DELETE set null ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "PresetVrSpaces" ADD CONSTRAINT "PresetVrSpaces_createdByUserId_Users_userId_fk" FOREIGN KEY ("createdByUserId") REFERENCES "public"."Users"("userId") ON DELETE set null ON UPDATE cascade;
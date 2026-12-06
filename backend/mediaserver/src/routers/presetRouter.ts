import { z } from 'zod';
import { TRPCError } from '@trpc/server';
import { db, schema } from 'database';
import { eq, desc } from 'drizzle-orm';
import { AssetIdSchema } from 'schemas';
import { router, atLeastUserP, atLeastGodP } from '../trpc/trpc.js';

const assetOfType = async (assetId: z.infer<typeof AssetIdSchema>, type: 'model' | 'navmesh' | 'image') => {
  const [asset] = await db.select({ assetType: schema.assets.assetType }).from(schema.assets).where(eq(schema.assets.assetId, assetId));
  if (!asset || asset.assetType !== type) {
    throw new TRPCError({ code: 'BAD_REQUEST', message: `Filen är inte av typen ${type}` });
  }
};

export const presetRouter = router({
  // Everyone who may create environments sees the ready-made ones.
  list: atLeastUserP.query(async () => {
    return db.select({
      presetId: schema.presetVrSpaces.presetId,
      name: schema.presetVrSpaces.name,
      description: schema.presetVrSpaces.description,
      previewImage: schema.assets.generatedName,
    }).from(schema.presetVrSpaces)
      .leftJoin(schema.assets, eq(schema.presetVrSpaces.previewAssetId, schema.assets.assetId))
      .orderBy(desc(schema.presetVrSpaces.createdAt));
  }),
  create: atLeastGodP.input(z.object({
    name: z.string().trim().min(1).max(100),
    description: z.string().trim().max(1000).optional(),
    worldModelAssetId: AssetIdSchema,
    navMeshAssetId: AssetIdSchema,
    previewAssetId: AssetIdSchema.optional(),
  })).mutation(async ({ ctx, input }) => {
    await assetOfType(input.worldModelAssetId, 'model');
    await assetOfType(input.navMeshAssetId, 'navmesh');
    if (input.previewAssetId) await assetOfType(input.previewAssetId, 'image');
    const [created] = await db.insert(schema.presetVrSpaces).values({
      name: input.name,
      description: input.description || null,
      worldModelAssetId: input.worldModelAssetId,
      navMeshAssetId: input.navMeshAssetId,
      previewAssetId: input.previewAssetId ?? null,
      createdByUserId: ctx.userId,
    }).returning({ presetId: schema.presetVrSpaces.presetId });
    return created.presetId;
  }),
  // Only removes the list entry. The model files stay so environments that already use them keep working.
  delete: atLeastGodP.input(z.object({ presetId: z.string().uuid() })).mutation(async ({ input }) => {
    await db.delete(schema.presetVrSpaces).where(eq(schema.presetVrSpaces.presetId, input.presetId));
  }),
});

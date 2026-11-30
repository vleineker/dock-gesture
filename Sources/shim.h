// Layout dos toques do framework privado MultitouchSupport.
typedef struct { float x, y; } MTPoint;
typedef struct { MTPoint pos, vel; } MTVector;
typedef struct {
  int frame;
  double timestamp;
  int identifier, state, fingerId, handId;
  MTVector normalized;   // 0..1, origem no canto inferior esquerdo
  float size;
  int zero1;
  float angle, majorAxis, minorAxis;
  MTVector mm;
  int zero2[2];
  float unk2;
} MTFinger;

# Adapted from Atum V25.04 muscle.gd and lamina.gd for the clothed market cast.
extends RefCounted
# Reduced arm, trunk and leg dynamics. Measured joint paths drive a series-elastic
# tendon and pennated contractile belly for each compartment. SI throughout.
# This drives deformation only; it does not replace the skeletal controller.
# Columns: name, optimal fibre length, tendon slack, pennation, force scale.
const TABLE=[
 ["Biceps",.116,.161,.13,364.],
 ["Triceps",.125,.119,.21,483.],
 ["Brachialis",.091,.081,.16,306.],
 ["Deltoid",.104,.042,.29,329.],
 ["Posterior cuff",.085,.047,.22,222.],
 ["Forearm flexors",.082,.148,.18,176.],
 ["Extensors",.079,.143,.17,139.],
 ["Pectoral",.135,.043,.20,429.],
 ["Serratus",.131,.029,.08,212.],
 ["Trapezius",.139,.038,.13,319.],
 ["Oblique",.177,.092,.11,401.],
 ["Rectus",.19,.075,.064,269.]
]
const SIDES=[".L",".R"]
const ROUTE={"Biceps":0,"Triceps":1,"Elbow return":2,"Deltoid cap":3,"Rotator cuff":4,
 "Forearm flexors":5,"Extensor cords":6,"Pectoral stretch":7,"Serratus pull":8,
 "Scapular glide":8,"Lower trapezius":9,"Clavicular ridge":9,"External oblique":10}
# Unit-speed shortening is positive in the force-velocity law. At isometric
# contraction fV is 1. Eccentric braking saturates at 1.36. Force at a given
# step is solved implicitly so rapid extension cannot drive tendon chatter.
class Bundle:
 var prominence=1.
 var id:String
 var l0:float
 var slack:float
 var phi:float
 var f0:float
 var h:float
 var axial:float
 var active:float
 var ratio:float
 var velocity:float
 var force:float
 var residual:float
 var radius:float
 var fullness:float
 var extension:float
 func _init(spec:Array,suffix:String):
  id=spec[0]+suffix
  l0=spec[1]
  slack=spec[2]
  phi=spec[3]
  f0=spec[4]
  h=sin(phi)
  axial=cos(phi)
  clear()
 func clear():
  active=.0
  ratio=1.
  velocity=.0
  force=.0
  fullness=.0
  radius=1.
  extension=.0
  residual=.0
 func advance(dt:float,drive:float,delta:float,first:bool):
  var request=clampf(drive,.016,.995)
  var tau=.014+.013*active if request>active else .049+.022*(1.-active)
  active=request if first else lerpf(active,request,1.-exp(-dt/tau))
  # Solve a normalized axial shortening e corresponding to tendon stretch.
  # At steady length, tendon stretch reduces belly length by the same distance.
  var axial_span=axial+clampf(delta/l0,-.22,.22)
  var lo=0.
  var hi=.087
  var fiber=ratio
  var rate=0.
  var transmitted=0.
  for solve in 14:
   extension=(lo+hi)*.5
   var projected=axial_span-extension*slack/l0
   fiber=sqrt(projected*projected+h*h)
   rate=0. if first else (fiber-ratio)/dt
   var q=clampf(-rate*.086,-1.8,1.)
   var fv=(1.-q)/(1.+3.8*q) if q>=0. else 1.+.36*(-q)/(.124-q)
   var z=(fiber-1.)/.396
   var passive=maxf(.0,fiber-1.027)
   var tension=maxf(0.,active*exp(-z*z)*fv+4.75*passive*passive+.009*rate)
   transmitted=extension*extension*541.
   residual=transmitted-(projected/fiber)*tension
   if residual<0.:lo=extension
   else:hi=extension
  ratio=fiber
  velocity=rate*l0
  force=transmitted*f0
  # pi (r0*r)^2 * (l0*ratio) = pi r0^2 l0. This model volume
  # applies to the idealized bundle, not the complete skinned surface.
  radius=1./sqrt(ratio)
  var shape=clampf(prominence*(.394*active+.32*transmitted+2.51*(radius-1.)),-.147,1.)
  fullness=shape if first else lerpf(fullness,shape,1.-exp(-dt*51.))

class Patch:
 var joint
 var xyz=Vector3.ZERO
 var dir=Vector3.ZERO
 var kind=""
 var width=.0
 var age=10.
 var strain=.0
 var mag=.0
 var latency=.0
 var origin=Vector3.ZERO
 var normal=Vector3.ZERO
 var preload_k=1.
 var depth=.0
 var residual=.0
 var total=.0
 var surface=PackedFloat64Array()
 var deep=PackedFloat64Array()
 var velocity=PackedFloat64Array()
 var flow=PackedFloat64Array()
 var display=PackedFloat64Array()
 func _init(name):
  kind=name
  for a in [surface,deep,velocity,flow,display]:a.resize(9)
  width=.126 if name=="body" else .072 if name=="guard" else .055
 func clear():
  for a in [surface,deep,velocity,flow,display]:a.fill(0.)
  age=10.
  depth=.0
  strain=.0
  mag=.0
  latency=0.
 func bind(bone,at,direction,impulse,load):
  joint=bone
  xyz=at
  dir=direction.normalized()
  age=0.
  preload_k=.89+.42*load
  # The broad-phase body envelope reaches the glove before the torso.
  # Phase the localized skin compression 25 ms later than the deep response.
  latency=.025 if kind=="body" else 0.
  var factor=.111 if kind=="body" else .071 if kind=="guard" else .123
  mag=clampf(impulse*factor,.0,1.33)
  if latency<=0.:excite()
 func excite():
  strain=minf(1.,strain+.75*mag)
  for j in 8:
   var profile=exp(-float(j*j)*.15)
   velocity[j]+=mag*profile
   flow[j]+=mag*profile*.411
 func advance(dt):
  if age>.47:return
  age+=dt
  if latency>.0000001:
   latency-=dt
   if latency<=.0000001:excite()
   return
  var k=preload_k*(1. if kind=="body" else 1.42 if kind=="guard" else 2.35)
  var sub=ceili(dt*720.)
  var h=dt/sub
  for i in sub:
   for j in 8:
    # Cylindrical divergence of the interface flux. The central cell
    # has a reflective pole and the final ring is tethered externally.
    var v=(1.+.5/maxf(.5,j))
    var inner=maxi(0,j-1)
    var ds=v*surface[j+1]+(2.-v)*surface[inner]-2.*surface[j]
    var dd=v*deep[j+1]+(2.-v)*deep[inner]-2.*deep[j]
    var fs=7880.*(deep[j]-surface[j])+43.*(flow[j]-velocity[j])
    velocity[j]+=h*(fs+k*(8640.*ds-2290.*surface[j])-35.*velocity[j])
    flow[j]+=h*(-.42*fs+k*(5085.*dd-1643.*deep[j])-32.*flow[j])
   for j in 8:
    surface[j]+=h*velocity[j]
    deep[j]+=h*flow[j]
  strain*=exp(-dt*8.32)
  # Project the displacement onto an annular return flow. This cancels
  # the first-order displaced volume on the tangent plane, before skinning.
  var cumulative=.0
  var norm=.0
  for i in 8:
   var r=i*.125
   var area=1./6. if i==0 else float(i)
   var w=r*r*(1.-r*r)
   cumulative+=surface[i]*area
   norm+=w*area
  residual=0.
  for i in 8:
   var r=i*.125
   display[i]=surface[i]-cumulative*r*r*(1.-r*r)/norm
   residual+=display[i]*(1./6. if i==0 else float(i))
  depth=display[0]
  total=cumulative
 func near():return Vector4(display[0],display[1],display[2],display[3])
 func far_ring():return Vector4(display[4],display[5],display[6],display[7])

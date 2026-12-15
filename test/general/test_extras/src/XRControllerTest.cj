/**
 * @file XRControllerTest
 * @brief test_extras: XRController 单元测试（纯逻辑，不涉及渲染）
 *
 * 检测 three.renderers.xr.XRController 能力：
 * - dispatchEvent 缓存最近事件并可经 getLastEvent 读取
 * - update 按约定输入源更新 targetRay 位姿
 * - 手部关节按 jointName 映射（不再固定 "default"）
 */
package test_extras

import std.unittest.*
import std.collection.*
import three.renderers.xr.XRController

public class XRControllerTest <: TestClass {
    public override func asTestSuite(): TestSuite {
        let suiteBuilder = TestSuite.builder("XRControllerTest")

        { =>
            let caseConfig = Configuration()
            let testFunc = { => test_event_cache(); () }
            suiteBuilder.add(UnitTestCase.create("test_event_cache", configuration: caseConfig, body: testFunc))
        }()

        { =>
            let caseConfig = Configuration()
            let testFunc = { => test_update_pose_and_hand_joints(); () }
            suiteBuilder.add(UnitTestCase.create("test_update_pose_and_hand_joints", configuration: caseConfig,
                body: testFunc))
        }()

        return suiteBuilder.build()
    }

    func test_event_cache() {
        let c = XRController()
        // 先创建 targetRay 空间，dispatchEvent 才会分发到该空间
        let space = c.getTargetRaySpace()
        let e = HashMap<String, Any>()
        e.add("type", "connected")
        c.dispatchEvent(e)
        assertEqual("控制器可读到最近事件", "true", c.getLastEvent().isSome(), true)
        assertEqual("空间缓存最近事件", "true", space.getLastEvent().isSome(), true)
    }

    func test_update_pose_and_hand_joints() {
        let c = XRController()

        let pose = HashMap<String, Any>()
        pose.add("x", 1.5)
        pose.add("y", 2.5)
        pose.add("z", -3.0)
        pose.add("qw", 1.0)

        let jointPose = HashMap<String, Any>()
        jointPose.add("x", 0.1)

        let joints = HashMap<String, Any>()
        joints.add("wrist", jointPose)

        let src = HashMap<String, Any>()
        src.add("targetRayPose", pose)
        src.add("handJoints", joints)

        c.update(src, HashMap<String, Any>(), HashMap<String, Any>())

        let tr = c.getTargetRaySpace()
        assertEqual("targetRay 位姿 x 更新", "true", tr.positionX == 1.5, true)
        assertEqual("targetRay visible", "true", tr.visible, true)

        let hand = c.getHandSpace()
        assertEqual("手部关节按名创建", "true", hand.joints.contains("wrist"), true)
        assertEqual("未使用 default 占位", "true", hand.joints.contains("default"), false)
    }
}
